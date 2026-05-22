<#
.SYNOPSIS
    Auto-classify raw/.quarantine/ files via Claude CLI (BL-37 module).
.DESCRIPTION
    Scans raw/.quarantine/ for files and asks Claude CLI to classify each into one of three buckets:
      - re_ingest_recommended  -> file moved back to raw/inbox/ with .skip-sensitivity-scan sidecar
                                  to prevent re-quarantine loop (ingest-batch.ps1 should honor this)
      - confirmed_sensitive    -> file deleted (with archive copy to raw/.quarantine-archive/{YYYY-MM}/)
      - user_review_required   -> left in place; surfaced via JSON sidecar for periodic-review.ps1

    Designed as auto-review-quarantine sibling of auto-review-needs-review.
    Only user_review_required items need human inspection.

    Output: evolution/reviews/{Month}/.quarantine-review-state.json (sidecar consumed by periodic-review.ps1).

    B-method (ASCII script + external Japanese prompts/messages txt).

.PARAMETER Month
    Target month in YYYY-MM format for sidecar location. Default: current month.
.PARAMETER SkipClaude
    Skip Claude CLI invocation (dry-run / sanity check).
.PARAMETER WhatIf
    Dry-run mode: list intended actions without moving/deleting files.
.PARAMETER BatchSize
    Number of files per Claude CLI call. Default: 10.
.PARAMETER LimitFiles
    Cap on number of files to process (0 = no cap). Default: 0.

.EXAMPLE
    .\quarantine-review.ps1
.EXAMPLE
    .\quarantine-review.ps1 -WhatIf
.EXAMPLE
    .\quarantine-review.ps1 -SkipClaude

.NOTES
    Author: Vault Archivist Project
    Created: 2026-05-11 (BL-37)
    Run policy: RemoteSigned
    Depends on: Invoke-ClaudeCli.ps1, quarantine-review-prompts.txt, claude CLI in PATH
    Master-only.
#>

[CmdletBinding(SupportsShouldProcess=$true)]
param(
    [string]$Month = (Get-Date -Format 'yyyy-MM'),
    [switch]$SkipClaude,
    [int]$BatchSize = 10,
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

$SHARED         = Join-Path $VAULT "_product\scripts"
$QUARANTINE     = Join-Path $VAULT "raw\.quarantine"
$QUARANTINE_ARCH= Join-Path $VAULT "raw\.quarantine-archive"
$INBOX          = Join-Path $VAULT "raw\inbox"
$REVIEWS_DIR    = Join-Path $VAULT "evolution\reviews"
$LOG_FILE       = Join-Path $VAULT "log.md"
$PROMPTS_FILE   = Join-Path $VAULT "_product\modules\quarantine-review\prompts\quarantine-review-prompts.txt"
$INVOKE_HELPER  = Join-Path $SHARED "Invoke-ClaudeCli.ps1"

. $INVOKE_HELPER

# ---- I/O helpers ----
function Write-NoBOM([string]$Path, [string]$Content) {
    [System.IO.File]::WriteAllText($Path, $Content, [System.Text.UTF8Encoding]::new($false))
}
function Append-NoBOM([string]$Path, [string]$Content) {
    [System.IO.File]::AppendAllText($Path, $Content, [System.Text.UTF8Encoding]::new($false))
}

# ---- Sensitive pattern detection (simplified, mirrors 機密情報ポリシー.md regex set) ----
$SENSITIVE_PATTERNS = @{
    'email'         = '[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}'
    'phone_jp'      = '0\d{1,4}-\d{1,4}-\d{4}'
    'credit_card'   = '\d{4}[- ]?\d{4}[- ]?\d{4}[- ]?\d{4}'
    'my_number'     = '\d{4}\s?\d{4}\s?\d{4}'
    'employee_id'   = 'EMP-\d{6}'
}

function Get-DetectedPatterns([string]$Text) {
    $hits = New-Object System.Collections.ArrayList
    if ([string]::IsNullOrEmpty($Text)) { return @($hits) }
    foreach ($k in $SENSITIVE_PATTERNS.Keys) {
        $rx = $SENSITIVE_PATTERNS[$k]
        if ([regex]::IsMatch($Text, $rx)) { [void]$hits.Add($k) }
    }
    return @($hits)
}

# ---- External prompts loader ----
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
$todayDate = (Get-Date).ToString('yyyy-MM-dd')
$todayStamp = $nowStamp

# Output paths under evolution/reviews/{Month}/
$REVIEW_MONTH_DIR = Join-Path $REVIEWS_DIR $Month
if (-not (Test-Path -LiteralPath $REVIEW_MONTH_DIR)) {
    if ($PSCmdlet.ShouldProcess($REVIEW_MONTH_DIR, "Create directory")) {
        New-Item -ItemType Directory -Path $REVIEW_MONTH_DIR -Force | Out-Null
    }
}
$STATE_OUT = Join-Path $REVIEW_MONTH_DIR $PROMPTS['quarantine_state_filename']

Write-Host "=== quarantine-review.ps1 (target month: $Month) ==="
Write-Host "VAULT: $VAULT"
if ($WhatIfPreference) { Write-Host "[DRY-RUN] No files will be moved or deleted." }
Write-Host ""

# ============================================================================
# Step 1: scan raw/.quarantine/
# ============================================================================
Write-Host "--- Step 1: scan raw/.quarantine/ ---"

$candidates = New-Object System.Collections.ArrayList
if (Test-Path -LiteralPath $QUARANTINE) {
    $qFiles = @(Get-ChildItem -LiteralPath $QUARANTINE -Filter "*.md" -File -ErrorAction SilentlyContinue)
    foreach ($f in $qFiles) {
        try {
            $text = [System.IO.File]::ReadAllText($f.FullName, [System.Text.Encoding]::UTF8)
        } catch { continue }
        if (-not $text) { continue }

        $detected = Get-DetectedPatterns -Text $text
        $excerpt = $text.TrimStart("`r","`n"," ","`t")
        if ($excerpt.Length -gt 600) { $excerpt = $excerpt.Substring(0, 600) }

        $relPath = $f.FullName.Substring($VAULT.Length).TrimStart('\','/').Replace('\','/')

        [void]$candidates.Add([pscustomobject]@{
            FullPath = $f.FullName
            FileName = $f.Name
            RelPath  = $relPath
            Detected = $detected
            Body     = $excerpt
            Text     = $text
        })
    }
}

$totalCount = @($candidates).Count
Write-Host "  quarantine files found: $totalCount"

if ($LimitFiles -gt 0 -and $totalCount -gt $LimitFiles) {
    $candidates = @($candidates | Select-Object -First $LimitFiles)
    Write-Host "  Limited to first $LimitFiles files (LimitFiles)."
}

if (@($candidates).Count -eq 0) {
    $emptyState = [ordered]@{
        month                  = $Month
        generated_at           = $nowStamp
        total                  = 0
        re_ingest_count        = 0
        sensitive_count        = 0
        user_review_count      = 0
        skipped_count          = 0
        re_ingest_recommended  = @()
        confirmed_sensitive    = @()
        user_review_required   = @()
        skipped                = @()
        message                = $PROMPTS['msg_quarantine_review_no_files']
    }
    if (-not $WhatIfPreference) {
        Write-NoBOM $STATE_OUT (($emptyState | ConvertTo-Json -Depth 6))
    }
    Write-Host "  No quarantine files. Done."
    exit 0
}

# ============================================================================
# Step 2: batch-classify via Claude CLI
# ============================================================================
Write-Host "--- Step 2: classify via Claude CLI (BatchSize: $BatchSize) ---"

$results = @{}   # filename -> decision object
$skippedCount = 0

if ($SkipClaude) {
    Write-Host "  SkipClaude: no classification performed."
    foreach ($c in $candidates) {
        $results[$c.FileName] = [pscustomobject]@{
            Decision = "skipped"
            Reason   = "SkipClaude mode"
        }
        $skippedCount++
    }
} else {
    $sysPrompt = $PROMPTS['quarantine_review_system']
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
    Write-Host "  Batches: $($batches.Count) (total files: $i)"

    $batchIdx = 0
    foreach ($batch in $batches) {
        $batchIdx++
        Write-Host "  Batch ${batchIdx}/$($batches.Count): $($batch.Count) files..."

        $contentSb = New-Object System.Text.StringBuilder
        foreach ($c in $batch) {
            [void]$contentSb.AppendLine("--- file ---")
            [void]$contentSb.AppendLine("filename: $($c.FileName)")
            [void]$contentSb.AppendLine("relpath: $($c.RelPath)")
            [void]$contentSb.AppendLine("detected_patterns: $($c.Detected -join ',')")
            [void]$contentSb.AppendLine("body_excerpt:")
            [void]$contentSb.AppendLine($c.Body)
            [void]$contentSb.AppendLine("")
        }

        $userPrompt = $PROMPTS['quarantine_review_user']
        $resp = $null
        try {
            $resp = Invoke-ClaudeCli -SystemPrompt $sysPrompt -Prompt $userPrompt -ExternalContent $contentSb.ToString() -TimeoutSec 240 -NoThrow
        } catch {
            Write-Warning "$($PROMPTS['msg_quarantine_review_call_failed']) $_"
            $resp = $null
        }

        if (-not $resp) {
            Write-Warning ("  Batch {0}: no response. Skipping {1} files." -f $batchIdx, $batch.Count)
            foreach ($c in $batch) {
                $results[$c.FileName] = [pscustomobject]@{ Decision = "skipped"; Reason = "claude no response" }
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
            Write-Warning "$($PROMPTS['msg_quarantine_review_json_parse_failed']) $_ (head: $head)"
            foreach ($c in $batch) {
                $results[$c.FileName] = [pscustomobject]@{ Decision = "skipped"; Reason = "json parse failed" }
                $skippedCount++
            }
            continue
        }

        $byName = @{}
        foreach ($item in @($parsedJson)) {
            if (-not $item) { continue }
            if (@($item.PSObject.Properties.Match('filename')).Count -eq 0) { continue }
            $fn = [string]$item.filename
            if (-not $fn) { continue }
            $byName[$fn] = $item
        }

        foreach ($c in $batch) {
            if ($byName.ContainsKey($c.FileName)) {
                $item = $byName[$c.FileName]
                $dec = ""
                $rsn = ""
                if (@($item.PSObject.Properties.Match('decision')).Count -gt 0) { $dec = [string]$item.decision }
                if (@($item.PSObject.Properties.Match('reason')).Count   -gt 0) { $rsn = [string]$item.reason }
                if ($dec -notin @('re_ingest_recommended','confirmed_sensitive','user_review_required')) {
                    $results[$c.FileName] = [pscustomobject]@{ Decision = "skipped"; Reason = "invalid decision: $dec" }
                    $skippedCount++
                } else {
                    $results[$c.FileName] = [pscustomobject]@{ Decision = $dec; Reason = $rsn }
                }
            } else {
                $results[$c.FileName] = [pscustomobject]@{ Decision = "skipped"; Reason = "no entry in response" }
                $skippedCount++
            }
        }
    }
}

# ============================================================================
# Step 3: apply decisions
# ============================================================================
Write-Host "--- Step 3: apply decisions ---"

$reIngestList    = New-Object System.Collections.ArrayList
$sensitiveList   = New-Object System.Collections.ArrayList
$userReviewList  = New-Object System.Collections.ArrayList
$skippedList     = New-Object System.Collections.ArrayList

# Archive directory for sensitive (move-out before delete)
$ARCH_MONTH_DIR = Join-Path $QUARANTINE_ARCH $Month

foreach ($c in $candidates) {
    if (-not $results.ContainsKey($c.FileName)) { continue }
    $dec = $results[$c.FileName]
    $entry = [pscustomobject]@{
        FileName = $c.FileName
        RelPath  = $c.RelPath
        Detected = ($c.Detected -join ',')
        Reason   = $dec.Reason
    }

    switch ($dec.Decision) {
        "re_ingest_recommended" {
            [void]$reIngestList.Add($entry)
            if (-not $WhatIfPreference) {
                # Move file back to raw/inbox/ with .skip-sensitivity-scan sidecar
                $destName = $c.FileName
                $dest = Join-Path $INBOX $destName
                $iter = 1
                while (Test-Path -LiteralPath $dest) {
                    $base = [IO.Path]::GetFileNameWithoutExtension($destName)
                    $ext  = [IO.Path]::GetExtension($destName)
                    $dest = Join-Path $INBOX ("{0}_reingest_{1}{2}" -f $base, $iter, $ext)
                    $iter++
                }
                if ($PSCmdlet.ShouldProcess($c.FullPath, "Move back to $dest")) {
                    Move-Item -LiteralPath $c.FullPath -Destination $dest -Force
                    # Sidecar to signal ingest-batch.ps1 to skip sensitivity scan
                    $sidecar = "$dest.skip-sensitivity-scan"
                    Write-NoBOM $sidecar ("reason: $($dec.Reason)`nrestored_at: $todayStamp`nfrom: raw/.quarantine/$($c.FileName)`n")
                }
                Append-NoBOM $LOG_FILE ("{0} | quarantine-review | re_ingest_recommended: {1} -> raw/inbox/ (reason: {2})`n" -f $todayStamp, $c.FileName, $dec.Reason)
            }
        }
        "confirmed_sensitive" {
            [void]$sensitiveList.Add($entry)
            if (-not $WhatIfPreference) {
                # Archive then delete (defense in depth)
                if (-not (Test-Path -LiteralPath $ARCH_MONTH_DIR)) {
                    if ($PSCmdlet.ShouldProcess($ARCH_MONTH_DIR, "Create archive directory")) {
                        New-Item -ItemType Directory -Path $ARCH_MONTH_DIR -Force | Out-Null
                    }
                }
                $archDest = Join-Path $ARCH_MONTH_DIR $c.FileName
                $iter = 1
                while (Test-Path -LiteralPath $archDest) {
                    $base = [IO.Path]::GetFileNameWithoutExtension($c.FileName)
                    $ext  = [IO.Path]::GetExtension($c.FileName)
                    $archDest = Join-Path $ARCH_MONTH_DIR ("{0}_{1}{2}" -f $base, $iter, $ext)
                    $iter++
                }
                if ($PSCmdlet.ShouldProcess($c.FullPath, "Archive to $archDest then delete")) {
                    Move-Item -LiteralPath $c.FullPath -Destination $archDest -Force
                }
                Append-NoBOM $LOG_FILE ("{0} | quarantine-review | confirmed_sensitive: {1} -> {2} (reason: {3})`n" -f $todayStamp, $c.FileName, ("raw/.quarantine-archive/$Month/"), $dec.Reason)
            }
        }
        "user_review_required" {
            [void]$userReviewList.Add($entry)
            # Leave file in place
        }
        default {
            [void]$skippedList.Add($entry)
        }
    }
}

$reIngestCount    = @($reIngestList).Count
$sensitiveCount   = @($sensitiveList).Count
$userReviewCount  = @($userReviewList).Count
$skippedFinalCount= @($skippedList).Count

Write-Host "  re_ingest_recommended: $reIngestCount"
Write-Host "  confirmed_sensitive:   $sensitiveCount"
Write-Host "  user_review_required:  $userReviewCount"
Write-Host "  skipped:               $skippedFinalCount"

# ============================================================================
# Step 4: write JSON sidecar
# ============================================================================
Write-Host "--- Step 4: write JSON sidecar ---"

function ToEntryArray($list) {
    $arr = @()
    foreach ($e in $list) {
        $arr += [ordered]@{
            filename = $e.FileName
            relpath  = $e.RelPath
            detected = $e.Detected
            reason   = $e.Reason
        }
    }
    return ,$arr
}

$state = [ordered]@{
    month                 = $Month
    generated_at          = $nowStamp
    dry_run               = [bool]$WhatIfPreference
    total                 = @($candidates).Count
    re_ingest_count       = $reIngestCount
    sensitive_count       = $sensitiveCount
    user_review_count     = $userReviewCount
    skipped_count         = $skippedFinalCount
    re_ingest_recommended = (ToEntryArray $reIngestList)
    confirmed_sensitive   = (ToEntryArray $sensitiveList)
    user_review_required  = (ToEntryArray $userReviewList)
    skipped               = (ToEntryArray $skippedList)
}

if (-not $WhatIfPreference) {
    Write-NoBOM $STATE_OUT (($state | ConvertTo-Json -Depth 6))
    Write-Host "  State sidecar: $STATE_OUT"
} else {
    Write-Host "  [DRY-RUN] would write: $STATE_OUT"
}

# ---- log.md summary append ----
if (-not $WhatIfPreference -and (Test-Path -LiteralPath $LOG_FILE)) {
    $logLine = "{0} | quarantine-review | {1} {2} (total: {3}, re_ingest: {4}, sensitive: {5}, user_review: {6}, skipped: {7})`n" -f `
        $todayStamp, $Month, $PROMPTS['log_label_quarantine_review'], `
        (@($candidates).Count), $reIngestCount, $sensitiveCount, $userReviewCount, $skippedFinalCount
    Append-NoBOM $LOG_FILE $logLine
}

Write-Host ""
Write-Host "=== quarantine-review.ps1 done ==="
exit 0
