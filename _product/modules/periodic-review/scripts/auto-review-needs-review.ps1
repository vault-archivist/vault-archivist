<#
.SYNOPSIS
    Auto-classify wiki/atomic/ needs_review notes via Claude CLI (BL-19 Feature A).
.DESCRIPTION
    Scans wiki/atomic/ for review_status: needs_review files and asks Claude CLI to
    classify each note into one of three buckets:
      - approved              -> frontmatter rewritten to review_status: approved
      - unsorted              -> file moved to wiki/_unsorted/
      - user_review_required  -> left in place; surfaced via JSON sidecar for periodic-review.ps1

    Designed for "user-action zero" policy: Claude proposes, batch executes.
    Only user_review_required items need human inspection.

    Output: evolution/reviews/{Month}/.auto-review-state.json (sidecar consumed by periodic-review.ps1).
    No standalone markdown files; periodic-review.ps1 merges sidecar data into summary.md / details.md.

    B-method (ASCII script + external Japanese prompts/messages txt).

.PARAMETER Month
    Target month in YYYY-MM format. Default: current month.
.PARAMETER SkipClaude
    Skip Claude CLI invocation. Used for dry-run / sanity check.
.PARAMETER WhatIf
    Dry-run mode: list intended actions without writing files or moving items.
.PARAMETER BatchSize
    Number of notes per Claude CLI call. Default: 15.
.PARAMETER LimitFiles
    Cap on number of needs_review files to process (0 = no cap). Default: 0.

.EXAMPLE
    .\auto-review-needs-review.ps1
.EXAMPLE
    .\auto-review-needs-review.ps1 -WhatIf
.EXAMPLE
    .\auto-review-needs-review.ps1 -LimitFiles 5 -BatchSize 5

.NOTES
    Author: Vault Archivist Project
    Created: 2026-05-11 (BL-19)
    Run policy: RemoteSigned
    Depends on: Invoke-ClaudeCli.ps1, periodic-review-prompts.txt, claude CLI in PATH
    Master-only.
#>

[CmdletBinding(SupportsShouldProcess=$true)]
param(
    [string]$Month = (Get-Date -Format 'yyyy-MM'),
    [switch]$SkipClaude,
    [int]$BatchSize = 15,
    [int]$LimitFiles = 0
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

if ($Month -notmatch '^\d{4}-\d{2}$') {
    throw "Invalid -Month format: '$Month'. Expected YYYY-MM."
}

# ---- Paths ----
$SCRIPTS  = $PSScriptRoot
$VAULT    = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $SCRIPTS)))

$SHARED        = Join-Path $VAULT "_product\scripts"
$WIKI_ATOMIC   = Join-Path $VAULT "wiki\atomic"
$WIKI_UNSORTED = Join-Path $VAULT "wiki\_unsorted"
$REVIEWS_DIR   = Join-Path $VAULT "evolution\reviews"
$LOG_FILE      = Join-Path $VAULT "log.md"
$PROMPTS_FILE  = Join-Path $VAULT "_product\modules\periodic-review\prompts\periodic-review-prompts.txt"
$INVOKE_HELPER = Join-Path $SHARED "Invoke-ClaudeCli.ps1"

. $INVOKE_HELPER

# ---- I/O helpers ----
function Write-NoBOM([string]$Path, [string]$Content) {
    [System.IO.File]::WriteAllText($Path, $Content, [System.Text.UTF8Encoding]::new($false))
}
function Append-NoBOM([string]$Path, [string]$Content) {
    [System.IO.File]::AppendAllText($Path, $Content, [System.Text.UTF8Encoding]::new($false))
}

# ---- Frontmatter helpers (shared with periodic-review.ps1) ----
function Parse-Frontmatter([string]$Text) {
    $result = [pscustomobject]@{
        Front    = [ordered]@{}
        Body     = $Text
        HasFront = $false
        RawFront = ""
    }
    if ([string]::IsNullOrEmpty($Text)) { return $result }
    $pattern = '^\s*---\r?\n((?:.|\r?\n)*?)\r?\n---\r?\n?'
    $m = [regex]::Match($Text, $pattern)
    if (-not $m.Success) { return $result }

    $result.HasFront = $true
    $result.RawFront = $m.Value
    $result.Body     = $Text.Substring($m.Length)
    $rawYaml         = $m.Groups[1].Value

    $front = [ordered]@{}
    $lines = $rawYaml -split "\r?\n"
    $currentKey  = $null
    $currentList = $null
    foreach ($line in $lines) {
        if ($line -match '^([A-Za-z_][A-Za-z0-9_]*):\s*$') {
            if ($currentKey -and $null -ne $currentList) { $front[$currentKey] = $currentList }
            $currentKey  = $matches[1]
            $currentList = New-Object System.Collections.ArrayList
        } elseif ($line -match '^\s+-\s*(.+?)\s*$' -and $currentKey -and $null -ne $currentList) {
            $val = $matches[1]
            if ($val -match '^"(.+)"$') { $val = $matches[1] }
            elseif ($val -match "^'(.+)'$") { $val = $matches[1] }
            [void]$currentList.Add($val)
        } elseif ($line -match '^([A-Za-z_][A-Za-z0-9_]*):\s*(.+?)\s*$') {
            if ($currentKey -and $null -ne $currentList) {
                $front[$currentKey] = $currentList
                $currentList = $null
            }
            $key = $matches[1]
            $val = $matches[2]
            if ($val -match '^\[(.*)\]$') {
                $items = $matches[1]
                $arr = New-Object System.Collections.ArrayList
                if ($items.Trim()) {
                    foreach ($it in $items -split ',') {
                        $iv = $it.Trim()
                        if ($iv -match '^"(.+)"$') { $iv = $matches[1] }
                        elseif ($iv -match "^'(.+)'$") { $iv = $matches[1] }
                        [void]$arr.Add($iv)
                    }
                }
                $front[$key] = $arr
            } else {
                $front[$key] = $val
            }
            $currentKey = $key
        }
    }
    if ($currentKey -and $null -ne $currentList) { $front[$currentKey] = $currentList }

    $result.Front = $front
    return $result
}

function Quote-Yaml([string]$s) {
    if ([string]::IsNullOrEmpty($s)) { return '""' }
    if ($s -match '[:"\[\]{}#&*>|!%@`,?]' -or $s.StartsWith('-') -or $s.StartsWith(' ') -or $s.EndsWith(' ')) {
        $escaped = $s -replace '\\', '\\' -replace '"', '\"'
        return "`"$escaped`""
    }
    return $s
}

function Serialize-Frontmatter([System.Collections.IDictionary]$Front) {
    $sb = New-Object System.Text.StringBuilder
    [void]$sb.AppendLine("---")
    foreach ($key in $Front.Keys) {
        $v = $Front[$key]
        if ($v -is [System.Collections.IList] -and $v -isnot [string]) {
            if ($v.Count -eq 0) {
                [void]$sb.AppendLine("${key}: []")
            } else {
                [void]$sb.AppendLine("${key}:")
                foreach ($item in $v) {
                    if ($item -is [string]) {
                        [void]$sb.AppendLine("  - $(Quote-Yaml $item)")
                    } else {
                        [void]$sb.AppendLine("  - $item")
                    }
                }
            }
        } else {
            if ($v -is [string]) {
                [void]$sb.AppendLine("${key}: $(Quote-Yaml $v)")
            } else {
                [void]$sb.AppendLine("${key}: $v")
            }
        }
    }
    [void]$sb.AppendLine("---")
    return $sb.ToString()
}

function Load-Prompts([string]$Path) {
    if (-not (Test-Path -LiteralPath $Path)) { throw "Prompts file not found: $Path" }
    $lines = [System.IO.File]::ReadAllLines($Path, [System.Text.Encoding]::UTF8)
    $result = @{}
    $currentKey = $null
    $sb = New-Object System.Text.StringBuilder
    foreach ($line in $lines) {
        if ($line -match '^@@(\w+)\s*$') {
            if ($currentKey) { $result[$currentKey] = $sb.ToString().TrimEnd("`r","`n") }
            $currentKey = $matches[1]
            $sb = New-Object System.Text.StringBuilder
        } elseif ($currentKey -ne $null) {
            [void]$sb.AppendLine($line)
        }
    }
    if ($currentKey) { $result[$currentKey] = $sb.ToString().TrimEnd("`r","`n") }
    return $result
}

$PROMPTS = Load-Prompts $PROMPTS_FILE
$nowStamp = (Get-Date).ToString('yyyy-MM-dd HH:mm')

# Output paths under evolution/reviews/{Month}/
$REVIEW_MONTH_DIR = Join-Path $REVIEWS_DIR $Month
if (-not (Test-Path -LiteralPath $REVIEW_MONTH_DIR)) {
    if ($PSCmdlet.ShouldProcess($REVIEW_MONTH_DIR, "Create directory")) {
        New-Item -ItemType Directory -Path $REVIEW_MONTH_DIR -Force | Out-Null
    }
}

$STATE_OUT = Join-Path $REVIEW_MONTH_DIR $PROMPTS['auto_review_state_filename']

Write-Host "=== auto-review-needs-review.ps1 (target month: $Month) ==="
Write-Host "VAULT: $VAULT"
if ($WhatIfPreference) { Write-Host "[DRY-RUN] No files will be written or moved." }
Write-Host ""

# ============================================================================
# Step 1: scan wiki/atomic/ for needs_review files
# ============================================================================
Write-Host "--- Step 1: scan wiki/atomic/ for needs_review ---"

$candidates = New-Object System.Collections.ArrayList
$wikiFiles = @()
if (Test-Path -LiteralPath $WIKI_ATOMIC) {
    $wikiFiles = @(Get-ChildItem -LiteralPath $WIKI_ATOMIC -Recurse -Filter "*.md" -File -ErrorAction SilentlyContinue)
}

foreach ($f in $wikiFiles) {
    try {
        $text = [System.IO.File]::ReadAllText($f.FullName, [System.Text.Encoding]::UTF8)
    } catch { continue }
    if (-not $text) { continue }
    if ($text -notmatch '^\s*---') { continue }

    $parsed = Parse-Frontmatter $text
    if (-not $parsed.HasFront) { continue }
    $front = $parsed.Front
    if (-not $front.Contains('review_status')) { continue }
    if ([string]$front['review_status'] -ne 'needs_review') { continue }

    $title = ""
    if ($front.Contains('title')) { $title = [string]$front['title'] }
    if (-not $title) { $title = [IO.Path]::GetFileNameWithoutExtension($f.Name) }

    $conf = ""
    if ($front.Contains('confidence')) { $conf = [string]$front['confidence'] }
    $src = ""
    if ($front.Contains('source')) { $src = [string]$front['source'] }

    $rel = $f.FullName.Substring($WIKI_ATOMIC.Length).TrimStart('\','/')
    $parts = $rel -split '[\\/]+'
    $cat = ""
    if (@($parts).Count -ge 2) { $cat = $parts[0] }

    $relPath = $f.FullName.Substring($VAULT.Length).TrimStart('\','/').Replace('\','/')

    $bodyText = $parsed.Body
    if ($null -eq $bodyText) { $bodyText = "" }
    $excerpt = $bodyText.TrimStart("`r","`n"," ","`t")
    if ($excerpt.Length -gt 600) { $excerpt = $excerpt.Substring(0, 600) }

    [void]$candidates.Add([pscustomobject]@{
        FullPath = $f.FullName
        RelPath  = $relPath
        Title    = $title
        Category = $cat
        Conf     = $conf
        Source   = $src
        Body     = $excerpt
        Text     = $text
        Front    = $front
        ParsedBody = $parsed.Body
    })
}

$totalCount = @($candidates).Count
Write-Host "  needs_review files found: $totalCount"

if ($LimitFiles -gt 0 -and $totalCount -gt $LimitFiles) {
    $candidates = @($candidates | Select-Object -First $LimitFiles)
    Write-Host "  Limited to first $LimitFiles files (LimitFiles)."
}

if (@($candidates).Count -eq 0) {
    $emptyState = [ordered]@{
        month             = $Month
        generated_at      = $nowStamp
        total             = 0
        approved_count    = 0
        unsorted_count    = 0
        user_review_count = 0
        skipped_count     = 0
        approved          = @()
        unsorted          = @()
        user_review_required = @()
        skipped           = @()
        message           = $PROMPTS['msg_auto_review_no_files']
    }
    if (-not $WhatIfPreference) {
        Write-NoBOM $STATE_OUT (($emptyState | ConvertTo-Json -Depth 6))
    }
    Write-Host "  No needs_review files. Done."
    exit 0
}

# ============================================================================
# Step 2: batch-classify via Claude CLI
# ============================================================================
Write-Host "--- Step 2: classify via Claude CLI (BatchSize: $BatchSize) ---"

$results = @{}   # relpath -> decision object
$skippedCount = 0

if ($SkipClaude) {
    Write-Host "  SkipClaude: no classification performed."
    foreach ($c in $candidates) {
        $results[$c.RelPath] = [pscustomobject]@{
            Decision = "skipped"
            Reason   = "SkipClaude mode"
        }
        $skippedCount++
    }
} else {
    $sysPrompt = $PROMPTS['auto_review_system']
    $batches = New-Object System.Collections.ArrayList
    $current = New-Object System.Collections.ArrayList
    $i = 0
    foreach ($c in $candidates) {
        [void]$current.Add($c)
        $i++
        if ($current.Count -ge $BatchSize) {
            [void]$batches.Add($current)
            $current = New-Object System.Collections.ArrayList
        }
    }
    if ($current.Count -gt 0) { [void]$batches.Add($current) }
    Write-Host "  Batches: $($batches.Count) (total notes: $i)"

    $batchIdx = 0
    foreach ($batch in $batches) {
        $batchIdx++
        Write-Host "  Batch ${batchIdx}/$($batches.Count): $($batch.Count) notes..."

        $contentSb = New-Object System.Text.StringBuilder
        foreach ($c in $batch) {
            [void]$contentSb.AppendLine("--- note ---")
            [void]$contentSb.AppendLine("relpath: $($c.RelPath)")
            [void]$contentSb.AppendLine("title: $($c.Title)")
            [void]$contentSb.AppendLine("category: $($c.Category)")
            [void]$contentSb.AppendLine("confidence: $($c.Conf)")
            [void]$contentSb.AppendLine("source: $($c.Source)")
            [void]$contentSb.AppendLine("body_excerpt:")
            [void]$contentSb.AppendLine($c.Body)
            [void]$contentSb.AppendLine("")
        }

        $userPrompt = $PROMPTS['auto_review_user']
        $resp = $null
        try {
            $resp = Invoke-ClaudeCli -SystemPrompt $sysPrompt -Prompt $userPrompt -ExternalContent $contentSb.ToString() -TimeoutSec 240 -NoThrow
        } catch {
            Write-Warning "$($PROMPTS['msg_auto_review_call_failed']) $_"
            $resp = $null
        }

        if (-not $resp) {
            Write-Warning ("  Batch {0}: no response. Skipping {1} notes." -f $batchIdx, $batch.Count)
            foreach ($c in $batch) {
                $results[$c.RelPath] = [pscustomobject]@{ Decision = "skipped"; Reason = "claude no response" }
                $skippedCount++
            }
            continue
        }

        $jsonText = $resp.Trim()
        $jsonMatch = [regex]::Match($jsonText, '\[[\s\S]*\]', 'Singleline')
        if ($jsonMatch.Success) { $jsonText = $jsonMatch.Value }

        $parsedJson = $null
        try {
            $parsedJson = $jsonText | ConvertFrom-Json -ErrorAction Stop
        } catch {
            $head = $resp.Substring(0, [Math]::Min(160, $resp.Length))
            Write-Warning "$($PROMPTS['msg_auto_review_json_parse_failed']) $_ (head: $head)"
            foreach ($c in $batch) {
                $results[$c.RelPath] = [pscustomobject]@{ Decision = "skipped"; Reason = "json parse failed" }
                $skippedCount++
            }
            continue
        }

        # Index responses by relpath
        $byRel = @{}
        foreach ($item in @($parsedJson)) {
            if (-not $item) { continue }
            if (@($item.PSObject.Properties.Match('relpath')).Count -eq 0) { continue }
            $rp = [string]$item.relpath
            if (-not $rp) { continue }
            $byRel[$rp] = $item
        }

        foreach ($c in $batch) {
            if ($byRel.ContainsKey($c.RelPath)) {
                $item = $byRel[$c.RelPath]
                $dec = ""
                $rsn = ""
                if (@($item.PSObject.Properties.Match('decision')).Count -gt 0) { $dec = [string]$item.decision }
                if (@($item.PSObject.Properties.Match('reason')).Count   -gt 0) { $rsn = [string]$item.reason }
                if ($dec -notin @('approved','unsorted','user_review_required')) {
                    $results[$c.RelPath] = [pscustomobject]@{ Decision = "skipped"; Reason = "invalid decision: $dec" }
                    $skippedCount++
                } else {
                    $results[$c.RelPath] = [pscustomobject]@{ Decision = $dec; Reason = $rsn }
                }
            } else {
                $results[$c.RelPath] = [pscustomobject]@{ Decision = "skipped"; Reason = "no entry in response" }
                $skippedCount++
            }
        }
    }
}

# ============================================================================
# Step 3: apply decisions
# ============================================================================
Write-Host "--- Step 3: apply decisions ---"

$approvedList = New-Object System.Collections.ArrayList
$unsortedList = New-Object System.Collections.ArrayList
$userReviewList = New-Object System.Collections.ArrayList
$skippedList    = New-Object System.Collections.ArrayList

$todayDate = (Get-Date).ToString('yyyy-MM-dd')
$todayStamp = (Get-Date).ToString('yyyy-MM-dd HH:mm')

foreach ($c in $candidates) {
    if (-not $results.ContainsKey($c.RelPath)) { continue }
    $dec = $results[$c.RelPath]
    $entry = [pscustomobject]@{
        RelPath = $c.RelPath
        Title   = $c.Title
        Cat     = $c.Category
        Reason  = $dec.Reason
    }

    switch ($dec.Decision) {
        "approved" {
            [void]$approvedList.Add($entry)
            if (-not $WhatIfPreference) {
                # Rewrite frontmatter
                $front = $c.Front
                $front['review_status'] = 'approved'
                $front['auto_reviewed_at'] = $todayStamp
                $newFm = Serialize-Frontmatter $front
                $newText = $newFm + $c.ParsedBody
                if ($PSCmdlet.ShouldProcess($c.FullPath, "Set review_status=approved")) {
                    Write-NoBOM $c.FullPath $newText
                }
            }
        }
        "unsorted" {
            [void]$unsortedList.Add($entry)
            if (-not $WhatIfPreference) {
                if (-not (Test-Path -LiteralPath $WIKI_ATOMIC)) { continue }
                if (-not (Test-Path -LiteralPath $WIKI_UNSORTED)) {
                    if ($PSCmdlet.ShouldProcess($WIKI_UNSORTED, "Create directory")) {
                        New-Item -ItemType Directory -Path $WIKI_UNSORTED -Force | Out-Null
                    }
                }
                $destName = [IO.Path]::GetFileName($c.FullPath)
                $dest = Join-Path $WIKI_UNSORTED $destName
                # Avoid collision
                $i = 1
                while (Test-Path -LiteralPath $dest) {
                    $base = [IO.Path]::GetFileNameWithoutExtension($destName)
                    $ext  = [IO.Path]::GetExtension($destName)
                    $dest = Join-Path $WIKI_UNSORTED ("{0}_{1}{2}" -f $base, $i, $ext)
                    $i++
                }
                if ($PSCmdlet.ShouldProcess($c.FullPath, "Move to $dest")) {
                    Move-Item -LiteralPath $c.FullPath -Destination $dest -Force
                }
                $relDest = $dest.Substring($VAULT.Length).TrimStart('\','/').Replace('\','/')
                if (Test-Path -LiteralPath $LOG_FILE) {
                    Append-NoBOM $LOG_FILE ("{0} | auto-review | {1} -> {2} (reason: {3})`n" -f $todayStamp, $c.RelPath, $relDest, $dec.Reason)
                }
            }
        }
        "user_review_required" {
            [void]$userReviewList.Add($entry)
        }
        default {
            [void]$skippedList.Add($entry)
        }
    }
}

$approvedCount  = @($approvedList).Count
$unsortedCount  = @($unsortedList).Count
$userReviewCount = @($userReviewList).Count
$skippedFinalCount = @($skippedList).Count

Write-Host "  approved: $approvedCount"
Write-Host "  unsorted: $unsortedCount"
Write-Host "  user_review_required: $userReviewCount"
Write-Host "  skipped: $skippedFinalCount"

# ============================================================================
# Step 4: write JSON sidecar (.auto-review-state.json)
# ============================================================================
Write-Host "--- Step 4: write JSON sidecar ---"

function ToEntryArray($list) {
    $arr = @()
    foreach ($e in $list) {
        $arr += [ordered]@{
            relpath = $e.RelPath
            title   = $e.Title
            cat     = $e.Cat
            reason  = $e.Reason
        }
    }
    return ,$arr  # force array even when single element
}

$state = [ordered]@{
    month                = $Month
    generated_at         = $nowStamp
    dry_run              = [bool]$WhatIfPreference
    total                = @($candidates).Count
    approved_count       = $approvedCount
    unsorted_count       = $unsortedCount
    user_review_count    = $userReviewCount
    skipped_count        = $skippedFinalCount
    approved             = (ToEntryArray $approvedList)
    unsorted             = (ToEntryArray $unsortedList)
    user_review_required = (ToEntryArray $userReviewList)
    skipped              = (ToEntryArray $skippedList)
}

if (-not $WhatIfPreference) {
    Write-NoBOM $STATE_OUT (($state | ConvertTo-Json -Depth 6))
    Write-Host "  State sidecar: $STATE_OUT"
} else {
    Write-Host "  [DRY-RUN] would write: $STATE_OUT"
}

# ---- log.md append ----
if (-not $WhatIfPreference -and (Test-Path -LiteralPath $LOG_FILE)) {
    $logLine = "{0} | auto-review | {1} {2} (total: {3}, approved: {4}, unsorted: {5}, user_review: {6}, skipped: {7})`n" -f `
        $todayStamp, $Month, $PROMPTS['log_label_auto_review'], `
        (@($candidates).Count), $approvedCount, $unsortedCount, $userReviewCount, $skippedFinalCount
    Append-NoBOM $LOG_FILE $logLine
}

Write-Host ""
Write-Host "=== auto-review-needs-review.ps1 done ==="
exit 0
