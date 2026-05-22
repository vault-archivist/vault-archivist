<#
.SYNOPSIS
    Monthly review support batch (BL-19) for Second Brain Vault.
.DESCRIPTION
    Generates monthly review aids:
      1. needs_review listing: scan wiki/atomic/ for review_status: needs_review and
         emit a per-month listing under _planning/ (monthly recurrence of G-4).
      2. evolution/feedback pattern extraction: read this month's feedback files and
         ask Claude CLI to surface patterns repeated 3+ times. Output proposed in
         evolution/patterns/.
      3. lint-check.ps1 invocation for Vault health check.
      4. git log --oneline -5 + git status --short snapshot.
      5. Aggregated summary report under _planning/.

    B-method (ASCII script + external Japanese prompts/messages txt). All Japanese
    strings live in _product/modules/periodic-review/prompts/periodic-review-prompts.txt
    to avoid PowerShell 5.1 (ja-JP) Shift-JIS source decoding issues.

.PARAMETER Month
    Target month in YYYY-MM format. Default: current month (Get-Date 'yyyy-MM').
.PARAMETER SkipClaude
    Skip Claude CLI invocation. Pattern extraction is skipped (placeholder section
    written instead). Used for sanity runs without consuming Max plan quota.
.PARAMETER SkipLint
    Skip lint-check.ps1 invocation. Used when lint output is not needed.

.EXAMPLE
    .\periodic-review.ps1
.EXAMPLE
    .\periodic-review.ps1 -Month 2026-04 -SkipClaude
.EXAMPLE
    .\periodic-review.ps1 -SkipClaude -SkipLint

.NOTES
    Author: Vault Archivist Project
    Created: 2026-05-01
    Run policy: RemoteSigned (no -ExecutionPolicy Bypass needed in script body)
    Depends on: Invoke-ClaudeCli.ps1 (in _product/scripts/), claude CLI in PATH,
                lint-check.ps1 (in _product/scripts/),
                periodic-review-prompts.txt (UTF-8 no BOM)
    Master-only: this batch should run only on the master Windows PC.
#>

[CmdletBinding()]
param(
    [string]$Month = (Get-Date -Format 'yyyy-MM'),
    [switch]$SkipClaude,
    [switch]$SkipLint
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

# ---- Validate Month format ----
if ($Month -notmatch '^\d{4}-\d{2}$') {
    throw "Invalid -Month format: '$Month'. Expected YYYY-MM (e.g., 2026-05)."
}

# ---- Paths ----
# $SCRIPTS is derived from $PSScriptRoot so this script works in worktrees too.
$SCRIPTS  = $PSScriptRoot
# _product/modules/periodic-review/scripts -> _product/modules/periodic-review
#   -> _product/modules -> _product -> vault root (4 levels up)
$VAULT    = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $SCRIPTS)))

$SHARED        = Join-Path $VAULT "_product\scripts"
$WIKI_ATOMIC   = Join-Path $VAULT "wiki\atomic"
$FEEDBACK_DIR  = Join-Path $VAULT "evolution\feedback"
$PATTERNS_DIR  = Join-Path $VAULT "evolution\patterns"
$REVIEWS_DIR   = Join-Path $VAULT "evolution\reviews"     # F1 fix: 2026-05-11 移動先 (旧: _planning/)
$PLANNING_DIR  = Join-Path $VAULT "_planning"             # 計画書本体のみ参照（review 出力には使わない）
$LOG_FILE      = Join-Path $VAULT "log.md"
$PROMPTS_FILE  = Join-Path $VAULT "_product\modules\periodic-review\prompts\periodic-review-prompts.txt"
$LINT_SCRIPT   = Join-Path $SHARED "lint-check.ps1"
$INVOKE_HELPER = Join-Path $SHARED "Invoke-ClaudeCli.ps1"

# ---- Load common helper for Claude CLI ----
. $INVOKE_HELPER

# ---- I/O helpers (UTF-8 no BOM) ----
function Write-NoBOM([string]$Path, [string]$Content) {
    [System.IO.File]::WriteAllText($Path, $Content, [System.Text.UTF8Encoding]::new($false))
}
function Append-NoBOM([string]$Path, [string]$Content) {
    [System.IO.File]::AppendAllText($Path, $Content, [System.Text.UTF8Encoding]::new($false))
}

# ---- Pattern threshold (default: hit_count >= 3 -> promotion candidate ready) ----
$PATTERN_THRESHOLD = 3

# ---- Frontmatter parser (minimal YAML, copied from wikilink-batch.ps1) ----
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

# ---- Quote-Yaml (BL-35/F2 fix): values containing YAML special chars must be quoted ----
# Avoids Obsidian YAML parser failures when title contains ':' or other special chars
function Quote-Yaml([string]$s) {
    if ([string]::IsNullOrEmpty($s)) { return '""' }
    if ($s -match '[:"\[\]{}#&*>|!%@`,?]' -or $s.StartsWith('-') -or $s.StartsWith(' ') -or $s.EndsWith(' ')) {
        $escaped = $s -replace '\\', '\\' -replace '"', '\"'
        return "`"$escaped`""
    }
    return $s
}

# ---- Frontmatter serializer (block-list form for arrays, YAML-safe scalar quoting) ----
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
                    # Array items: quote string items that need YAML escaping (preserve numerics)
                    if ($item -is [string]) {
                        [void]$sb.AppendLine("  - $(Quote-Yaml $item)")
                    } else {
                        [void]$sb.AppendLine("  - $item")
                    }
                }
            }
        } else {
            # Scalar values: only quote strings that need YAML escaping (preserve numerics/booleans)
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

# ---- Pattern file I/O helpers ----
function Get-PatternFilePath([string]$PatternId) {
    return Join-Path $PATTERNS_DIR ("{0}.md" -f $PatternId)
}

function Load-Pattern([string]$Path) {
    # Returns pscustomobject @{ Path; PatternId; Front (ordered hashtable); Body }
    if (-not (Test-Path -LiteralPath $Path)) { return $null }
    try {
        $text = [System.IO.File]::ReadAllText($Path, [System.Text.Encoding]::UTF8)
    } catch { return $null }
    $parsed = Parse-Frontmatter $text
    if (-not $parsed.HasFront) { return $null }
    $front = $parsed.Front
    if (-not $front.Contains('pattern_id')) { return $null }
    return [pscustomobject]@{
        Path      = $Path
        PatternId = [string]$front['pattern_id']
        Front     = $front
        Body      = $parsed.Body
    }
}

function Load-AllPatterns() {
    $list = New-Object System.Collections.ArrayList
    if (-not (Test-Path -LiteralPath $PATTERNS_DIR)) { return $list }
    $files = Get-ChildItem -LiteralPath $PATTERNS_DIR -Filter "*.md" -File -ErrorAction SilentlyContinue
    foreach ($f in $files) {
        # Skip legacy aggregation files like {YYYY-MM}_候補.md (no pattern_id frontmatter)
        $p = Load-Pattern $f.FullName
        if ($p) { [void]$list.Add($p) }
    }
    return $list
}

function Save-Pattern([pscustomobject]$Pattern) {
    $fm   = Serialize-Frontmatter $Pattern.Front
    $body = $Pattern.Body
    if (-not $body) { $body = "" }
    Write-NoBOM $Pattern.Path ($fm + $body)
}

function New-PatternFile([string]$PatternId, [string]$Title, [string]$Type, [string]$Description, [string]$FeedbackFilename, [string]$Today) {
    $front = [ordered]@{}
    $front['pattern_id']         = $PatternId
    $front['title']              = $Title
    $front['type']               = $Type
    $front['hit_count']          = 1
    $front['first_seen']         = $Today
    $front['last_seen']          = $Today
    $front['related_feedbacks']  = (New-Object System.Collections.ArrayList)
    [void]$front['related_feedbacks'].Add($FeedbackFilename)
    $front['promotion_status']   = 'candidate'
    $front['threshold']          = $PATTERN_THRESHOLD

    # B-method (BL-35 fix): body template from external prompts.txt
    if ($script:PROMPTS -and $script:PROMPTS.ContainsKey('new_pattern_body_template')) {
        $body = $script:PROMPTS['new_pattern_body_template'].Replace('{DESCRIPTION}', $Description)
    } else {
        $body = "`n## Description`n`n$Description`n"
    }

    return [pscustomobject]@{
        Path      = Get-PatternFilePath $PatternId
        PatternId = $PatternId
        Front     = $front
        Body      = $body
    }
}

function Update-PatternHit([pscustomobject]$Pattern, [string]$FeedbackFilename, [string]$Today) {
    # Increment hit_count, append related_feedbacks (dedupe), update last_seen.
    # Returns $true if newly reached threshold (status flipped to 'ready').
    $front = $Pattern.Front

    # related_feedbacks list (create if missing)
    if (-not $front.Contains('related_feedbacks') -or -not ($front['related_feedbacks'] -is [System.Collections.IList])) {
        $front['related_feedbacks'] = (New-Object System.Collections.ArrayList)
    }
    $existing = @($front['related_feedbacks'])
    if ($existing -notcontains $FeedbackFilename) {
        [void]$front['related_feedbacks'].Add($FeedbackFilename)
        # hit_count increments only on NEW feedback association
        $oldCount = 0
        if ($front.Contains('hit_count')) {
            try { $oldCount = [int]$front['hit_count'] } catch { $oldCount = 0 }
        }
        $newCount = $oldCount + 1
        $front['hit_count'] = $newCount

        # threshold (preserve if already set)
        if (-not $front.Contains('threshold')) { $front['threshold'] = $PATTERN_THRESHOLD }
        $thr = $PATTERN_THRESHOLD
        try { $thr = [int]$front['threshold'] } catch { $thr = $PATTERN_THRESHOLD }

        # promotion_status: candidate -> ready when crossing threshold
        $promotedFlip = $false
        if (-not $front.Contains('promotion_status')) { $front['promotion_status'] = 'candidate' }
        $status = [string]$front['promotion_status']
        if ($status -ne 'promoted' -and $newCount -ge $thr -and $status -ne 'ready') {
            $front['promotion_status'] = 'ready'
            $promotedFlip = $true
        }

        # last_seen
        $front['last_seen'] = $Today
        if (-not $front.Contains('first_seen')) { $front['first_seen'] = $Today }

        return $promotedFlip
    }
    return $false
}

# ---- External prompts loader (B-method, copied from wikilink-batch.ps1 convention) ----
function Load-Prompts([string]$Path) {
    if (-not (Test-Path -LiteralPath $Path)) {
        throw "Prompts file not found: $Path"
    }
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
            # Inside an @@ section: append every line (including markdown headers).
            # File-level comments (# ... at the top) are naturally skipped because
            # $currentKey is $null until the first @@key marker is seen.
            [void]$sb.AppendLine($line)
        }
    }
    if ($currentKey) { $result[$currentKey] = $sb.ToString().TrimEnd("`r","`n") }
    return $result
}

$PROMPTS = Load-Prompts $PROMPTS_FILE
$nowStamp = (Get-Date).ToString('yyyy-MM-dd HH:mm')
$todayStr = (Get-Date).ToString('yyyy-MM-dd HH:mm')

# F1 fix (2026-05-11): review output destination moved from _planning/ to evolution/reviews/{YYYY-MM}/
# 2-file consolidation (2026-05-11): summary.md (user-facing) + details.md (audit trail).
# auto-review-needs-review.ps1 emits .auto-review-state.json sidecar, which periodic-review.ps1
# consumes and merges into the two markdown files.
$REVIEW_MONTH_DIR     = Join-Path $REVIEWS_DIR $Month
$PATTERNS_OUT         = Join-Path $PATTERNS_DIR     ($PROMPTS['patterns_filename_template']     -f $Month)
$SUMMARY_OUT          = Join-Path $REVIEW_MONTH_DIR $PROMPTS['summary_filename_template']
$DETAILS_OUT          = Join-Path $REVIEW_MONTH_DIR $PROMPTS['details_filename_template']
$AUTO_REVIEW_STATE    = Join-Path $REVIEW_MONTH_DIR $PROMPTS['auto_review_state_filename']
$QUARANTINE_REVIEW_STATE = Join-Path $REVIEW_MONTH_DIR ".quarantine-review-state.json"  # BL-37 sidecar
$RULES_PROPOSALS_DIR  = Join-Path $REVIEW_MONTH_DIR $PROMPTS['rules_proposal_dir_name']

# Aggregated summary lines
$summaryLines = New-Object System.Collections.ArrayList

function Add-Summary([string]$Line) {
    [void]$summaryLines.Add($Line)
    Write-Host $Line
}

Write-Host "=== periodic-review.ps1 (target month: $Month) ==="
Write-Host "VAULT: $VAULT"
Write-Host ""

# ============================================================================
# Step 1: needs_review listing
# ============================================================================
Write-Host "--- Step 1: needs_review listing ---"

# Ensure output dir (evolution/reviews/{YYYY-MM}/ — F1 fix)
if (-not (Test-Path -LiteralPath $REVIEW_MONTH_DIR)) {
    New-Item -ItemType Directory -Path $REVIEW_MONTH_DIR -Force | Out-Null
}

$needsReview = New-Object System.Collections.ArrayList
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

    # Frontmatter slice
    $fmMatch = [regex]::Match($text, '^\s*---\r?\n((?:.|\r?\n)*?)\r?\n---', 'Singleline')
    if (-not $fmMatch.Success) { continue }
    $fm = $fmMatch.Groups[1].Value

    if ($fm -notmatch 'review_status\s*:\s*needs_review') { continue }

    $title = ""
    if ($fm -match '(?m)^\s*title\s*:\s*(.+?)\s*$') {
        $title = $matches[1].Trim('"',"'")
    }
    if (-not $title) {
        $title = [IO.Path]::GetFileNameWithoutExtension($f.Name)
    }

    $conf = ""
    if ($fm -match '(?m)^\s*confidence\s*:\s*([\d.]+)\s*$') { $conf = $matches[1] }

    $created = ""
    if ($fm -match '(?m)^\s*created\s*:\s*([^\r\n]+?)\s*$') { $created = $matches[1].Trim('"',"'") }

    # Category from parent dir under wiki/atomic/
    $cat = ""
    $rel = $f.FullName.Substring($WIKI_ATOMIC.Length).TrimStart('\','/')
    $parts = $rel -split '[\\/]+'
    if ($parts.Count -ge 2) { $cat = $parts[0] }

    $relPath = $f.FullName.Substring($VAULT.Length).TrimStart('\','/').Replace('\','/')

    [void]$needsReview.Add([pscustomobject]@{
        Cat     = $cat
        Conf    = $conf
        Created = $created
        Title   = $title
        Path    = $relPath
    })
}

# Sort: confidence ascending (lowest priority first), then created ascending
$sorted = $needsReview | Sort-Object @{
    Expression = {
        if ($_.Conf) { try { [double]$_.Conf } catch { 1.0 } } else { 1.0 }
    }
}, @{
    Expression = { $_.Created }
}

$totalNeedsReview = $sorted.Count

# Build needs_review table (embedded in details.md later)
$needsReviewTable = New-Object System.Text.StringBuilder
[void]$needsReviewTable.AppendLine("| # | Cat | Conf | Created | Title | Path |")
[void]$needsReviewTable.AppendLine("|---|---|---|---|---|---|")
$idx = 1
foreach ($r in $sorted) {
    $tEsc = ($r.Title -replace '\|', '\|')
    [void]$needsReviewTable.AppendLine("| $idx | $($r.Cat) | $($r.Conf) | $($r.Created) | $tEsc | $($r.Path) |")
    $idx++
}
Add-Summary "  needs_review files: $totalNeedsReview"
Write-Host ""

# ============================================================================
# Step 2: evolution/feedback pattern extraction (Claude CLI)
# ============================================================================
Write-Host "--- Step 2: evolution/feedback pattern extraction ---"

# Ensure patterns dir
if (-not (Test-Path -LiteralPath $PATTERNS_DIR)) {
    New-Item -ItemType Directory -Path $PATTERNS_DIR -Force | Out-Null
}

# Collect this month's feedback files (filename starts with YYYY-MM-)
$feedbackFiles = @()
if (Test-Path -LiteralPath $FEEDBACK_DIR) {
    # Filter on the YYYY-MM prefix in the filename. Subdirectories with YYYY-MM are
    # also a possibility; we cover both by recursing and matching filename.
    $allFb = Get-ChildItem -LiteralPath $FEEDBACK_DIR -Recurse -Filter "*.md" -File -ErrorAction SilentlyContinue
    foreach ($f in $allFb) {
        if ($f.Name -match ('^' + [regex]::Escape($Month) + '-\d{2}_')) {
            $feedbackFiles += $f
        }
    }
}

$patternsHeader     = $PROMPTS['patterns_header_template'].Replace('{MONTH}', $Month).Replace('{GENERATED_AT}', $nowStamp)
$feedbackHeaderText = $PROMPTS['feedback_files_header']
$patternsHeaderText = $PROMPTS['patterns_extracted_header']

if (@($feedbackFiles).Count -eq 0) {
    # No feedback for this month
    $body = $patternsHeader + "`n" + $PROMPTS['msg_no_feedback_files'] + "`n"
    Write-NoBOM $PATTERNS_OUT $body
    Add-Summary "  feedback files: 0 (no pattern extraction)"
    Add-Summary "  Output: $PATTERNS_OUT"
} elseif ($SkipClaude) {
    # Claude skipped: just list this month's feedback and existing patterns (no mutation)
    $existingPatterns = Load-AllPatterns
    $body = $patternsHeader + "`n" + $PROMPTS['msg_pattern_match_skipped'] + "`n`n" +
            $feedbackHeaderText + " ($(@($feedbackFiles).Count))`n`n"
    foreach ($f in $feedbackFiles) {
        $body += "- $($f.Name)`n"
    }
    $body += "`n" + $PROMPTS['msg_cumulative_patterns_header'] + "`n`n"
    foreach ($p in ($existingPatterns | Sort-Object { [string]$_.PatternId })) {
        $st = ""; $hc = ""
        if ($p.Front.Contains('promotion_status')) { $st = [string]$p.Front['promotion_status'] }
        if ($p.Front.Contains('hit_count'))        { $hc = [string]$p.Front['hit_count'] }
        $body += "- [[$($p.PatternId)]] (hit_count: $hc, status: $st)`n"
    }
    $body += "`n"
    Write-NoBOM $PATTERNS_OUT $body
    Add-Summary "  feedback files: $(@($feedbackFiles).Count) (Claude skipped), existing patterns: $(@($existingPatterns).Count)"
    Add-Summary "  Output: $PATTERNS_OUT"
} else {
    # ---- Cumulative pattern matching (BL-27) ----
    # Load all existing patterns (cumulative across all months)
    $existingPatterns = Load-AllPatterns
    Write-Host "  Existing patterns loaded: $(@($existingPatterns).Count)"

    # Active patterns (not yet promoted) are matching candidates for Claude
    $activePatterns = @($existingPatterns | Where-Object {
        $st = ""
        if ($_.Front.Contains('promotion_status')) { $st = [string]$_.Front['promotion_status'] }
        $st -ne 'promoted'
    })
    Write-Host "  Active (non-promoted) patterns: $($activePatterns.Count)"

    # Build current_feedbacks section
    $todayStrShort = (Get-Date).ToString('yyyy-MM-dd')
    $fbSb = New-Object System.Text.StringBuilder
    [void]$fbSb.AppendLine("=== current_feedbacks ===")
    foreach ($f in $feedbackFiles) {
        $rel = $f.FullName.Substring($VAULT.Length).TrimStart('\','/').Replace('\','/')
        try {
            $content = [System.IO.File]::ReadAllText($f.FullName, [System.Text.Encoding]::UTF8)
        } catch {
            $content = ""
        }
        # Extract topic / type from frontmatter for compact summary
        $fbParsed = Parse-Frontmatter $content
        $fbTopic  = ""
        $fbType   = ""
        if ($fbParsed.HasFront) {
            if ($fbParsed.Front.Contains('topic')) { $fbTopic = [string]$fbParsed.Front['topic'] }
            if ($fbParsed.Front.Contains('type'))  { $fbType  = [string]$fbParsed.Front['type'] }
        }
        [void]$fbSb.AppendLine("--- feedback ---")
        [void]$fbSb.AppendLine("filename: $($f.Name)")
        [void]$fbSb.AppendLine("relpath: $rel")
        [void]$fbSb.AppendLine("topic: $fbTopic")
        [void]$fbSb.AppendLine("type: $fbType")
        [void]$fbSb.AppendLine("content:")
        [void]$fbSb.AppendLine($content)
        [void]$fbSb.AppendLine("")
    }

    # Build existing_patterns section
    $epSb = New-Object System.Text.StringBuilder
    [void]$epSb.AppendLine("=== existing_patterns ===")
    foreach ($p in $activePatterns) {
        $epTitle = ""
        $epType  = ""
        $epDesc  = ""
        if ($p.Front.Contains('title')) { $epTitle = [string]$p.Front['title'] }
        if ($p.Front.Contains('type'))  { $epType  = [string]$p.Front['type'] }
        # Use body first 2 paragraphs as description if no explicit field
        $bodyTrim = $p.Body.TrimStart("`r","`n"," ","`t")
        if ($bodyTrim.Length -gt 400) { $epDesc = $bodyTrim.Substring(0, 400) } else { $epDesc = $bodyTrim }
        [void]$epSb.AppendLine("--- pattern ---")
        [void]$epSb.AppendLine("id: $($p.PatternId)")
        [void]$epSb.AppendLine("title: $epTitle")
        [void]$epSb.AppendLine("type: $epType")
        [void]$epSb.AppendLine("description:")
        [void]$epSb.AppendLine($epDesc)
        [void]$epSb.AppendLine("")
    }

    $externalContent = $epSb.ToString() + "`n" + $fbSb.ToString()

    $sysPrompt  = $PROMPTS['pattern_match_system']
    $userPrompt = $PROMPTS['pattern_match_user'].Replace('{MONTH}', $Month)

    Write-Host "  Calling Claude CLI for pattern matching (feedbacks: $(@($feedbackFiles).Count), existing patterns: $($activePatterns.Count))..."
    $resp = $null
    try {
        $resp = Invoke-ClaudeCli -SystemPrompt $sysPrompt -Prompt $userPrompt -ExternalContent $externalContent -TimeoutSec 240 -NoThrow
    } catch {
        Write-Warning "$($PROMPTS['msg_pattern_match_call_failed']) $_"
        $resp = $null
    }

    $matched     = @()
    $newPatterns = @()
    if ($resp) {
        $jsonText = $resp.Trim()
        # Try to extract a JSON object (the response should be { matched: [], new_patterns: [] })
        $jsonMatch = [regex]::Match($jsonText, '\{[\s\S]*\}', 'Singleline')
        if ($jsonMatch.Success) { $jsonText = $jsonMatch.Value }
        try {
            $parsed = $jsonText | ConvertFrom-Json -ErrorAction Stop
            if ($parsed) {
                if (@($parsed.PSObject.Properties.Match('matched')).Count -gt 0 -and $parsed.matched) {
                    $matched = @($parsed.matched)
                }
                if (@($parsed.PSObject.Properties.Match('new_patterns')).Count -gt 0 -and $parsed.new_patterns) {
                    $newPatterns = @($parsed.new_patterns)
                }
            }
        } catch {
            $head = $resp.Substring(0, [Math]::Min(160, $resp.Length))
            Write-Warning "$($PROMPTS['msg_pattern_match_json_parse_failed']) $_ (response head: $head)"
        }
    }

    # Index existing patterns for quick lookup
    $patternById = @{}
    foreach ($p in $existingPatterns) { $patternById[$p.PatternId] = $p }

    $hitsApplied   = 0
    $newCreated    = 0
    $promotedFlips = 0
    $readyAfter    = 0

    # Apply matched -> increment hit_count on existing patterns
    foreach ($m in $matched) {
        if (-not $m) { continue }
        $patternId = $null
        if (@($m.PSObject.Properties.Match('pattern_id')).Count -gt 0) { $patternId = [string]$m.pattern_id }
        $ffn = $null
        if (@($m.PSObject.Properties.Match('feedback_filename')).Count -gt 0) { $ffn = [string]$m.feedback_filename }
        if (-not $patternId -or -not $ffn) { continue }
        if (-not $patternById.ContainsKey($patternId)) {
            Write-Warning "  matched references unknown pattern_id: $patternId (feedback: $ffn) -- skipped"
            continue
        }
        $patObj = $patternById[$patternId]
        $flip = Update-PatternHit -Pattern $patObj -FeedbackFilename $ffn -Today $todayStrShort
        Save-Pattern $patObj
        $hitsApplied++
        if ($flip) { $promotedFlips++ }
    }

    # Apply new_patterns -> create new pattern files
    foreach ($np in $newPatterns) {
        if (-not $np) { continue }
        $sid = $null; $stitle = ""; $stype = ""; $sdesc = ""; $sffn = ""
        if (@($np.PSObject.Properties.Match('suggested_id')).Count      -gt 0) { $sid    = [string]$np.suggested_id }
        if (@($np.PSObject.Properties.Match('title')).Count             -gt 0) { $stitle = [string]$np.title }
        if (@($np.PSObject.Properties.Match('type')).Count              -gt 0) { $stype  = [string]$np.type }
        if (@($np.PSObject.Properties.Match('description')).Count       -gt 0) { $sdesc  = [string]$np.description }
        if (@($np.PSObject.Properties.Match('feedback_filename')).Count -gt 0) { $sffn   = [string]$np.feedback_filename }
        if (-not $sid -or -not $sffn) { continue }

        # Normalize id (kebab-case ASCII; if claude returns non-ASCII, keep as-is but strip path separators)
        $sid = $sid -replace '[\\/]', '-'
        if ($patternById.ContainsKey($sid)) {
            # Suggested id collided with existing -> treat as match (Update-PatternHit handles dedupe)
            $patObj = $patternById[$sid]
            $flip = Update-PatternHit -Pattern $patObj -FeedbackFilename $sffn -Today $todayStrShort
            Save-Pattern $patObj
            $hitsApplied++
            if ($flip) { $promotedFlips++ }
            continue
        }

        $newPat = New-PatternFile -PatternId $sid -Title $stitle -Type $stype -Description $sdesc -FeedbackFilename $sffn -Today $todayStrShort
        Save-Pattern $newPat
        $patternById[$sid] = $newPat
        $newCreated++
    }

    # Count current ready/candidate after updates
    $allAfter = Load-AllPatterns
    foreach ($p in $allAfter) {
        if ($p.Front.Contains('promotion_status') -and [string]$p.Front['promotion_status'] -eq 'ready') {
            $readyAfter++
        }
    }

    # Build per-month aggregation file (compat with previous output filename)
    $body = $patternsHeader + "`n"
    $body += $feedbackHeaderText + " ($(@($feedbackFiles).Count))`n`n"
    foreach ($f in $feedbackFiles) {
        $body += "- $($f.Name)`n"
    }
    $unit = $PROMPTS['msg_unit_kensuu']
    $body += "`n" + $PROMPTS['msg_cumulative_summary_header'] + "`n`n"
    $body += "- " + $PROMPTS['msg_cumulative_summary_new'] + ": $newCreated $unit`n"
    $body += "- " + $PROMPTS['msg_cumulative_summary_hits'] + ": $hitsApplied $unit`n"
    $body += "- " + $PROMPTS['msg_cumulative_summary_promoted'] + ": $promotedFlips $unit`n"
    $body += "- " + $PROMPTS['msg_cumulative_summary_total'] + ": $(@($allAfter).Count) $unit`n"
    $body += "- " + $PROMPTS['msg_cumulative_summary_ready'] + ": $readyAfter $unit`n`n"
    $body += $PROMPTS['msg_pattern_file_list_header'] + "`n`n"
    $body += "(``evolution/patterns/{pattern_id}.md``)`n`n"
    foreach ($p in ($allAfter | Sort-Object { [string]$_.PatternId })) {
        $st = ""; $hc = ""
        if ($p.Front.Contains('promotion_status')) { $st = [string]$p.Front['promotion_status'] }
        if ($p.Front.Contains('hit_count'))        { $hc = [string]$p.Front['hit_count'] }
        $body += "- [[$($p.PatternId)]] (hit_count: $hc, status: $st)`n"
    }
    $body += "`n"
    Write-NoBOM $PATTERNS_OUT $body
    Add-Summary "  feedback files: $(@($feedbackFiles).Count), new patterns: $newCreated, hits: $hitsApplied, promoted->ready: $promotedFlips"
    Add-Summary "  cumulative patterns: $(@($allAfter).Count), ready total: $readyAfter"
    Add-Summary "  Output: $PATTERNS_OUT"
}
Write-Host ""

# ============================================================================
# Step 3: lint-check.ps1 invocation
# ============================================================================
Write-Host "--- Step 3: lint-check.ps1 ---"

$lintOutput = ""
if ($SkipLint) {
    Add-Summary "  lint-check: skipped"
    $lintOutput = $PROMPTS['msg_lint_skipped']
} elseif (-not (Test-Path -LiteralPath $LINT_SCRIPT)) {
    Add-Summary "  lint-check: script not found ($LINT_SCRIPT)"
    $lintOutput = "lint-check.ps1 not found at $LINT_SCRIPT"
} else {
    # Capture lint-check console output by invoking as a child PowerShell process.
    # Using a child process keeps lint-check's Set-StrictMode and $ErrorActionPreference
    # state isolated from this script.
    try {
        $lintLines = & powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File $LINT_SCRIPT 2>&1
        $lintOutput = ($lintLines | Out-String)
        Write-Host $lintOutput
        Add-Summary "  lint-check: completed"
    } catch {
        $lintOutput = "lint-check.ps1 invocation failed: $_"
        Write-Warning $lintOutput
        Add-Summary "  lint-check: failed"
    }
}
Write-Host ""

# ============================================================================
# Step 4: git log + git status snapshot
# ============================================================================
Write-Host "--- Step 4: git status snapshot ---"

$gitLog    = ""
$gitStatus = ""
$gitOk = $true
try {
    Push-Location $VAULT
    $gitLog    = (& git log --oneline -5 2>&1) | Out-String
    $gitStatus = (& git status --short 2>&1) | Out-String
} catch {
    $gitOk = $false
    Write-Warning "git invocation failed: $_"
} finally {
    Pop-Location
}

if ($gitOk) {
    Write-Host "  git log (last 5):"
    Write-Host $gitLog
    Write-Host "  git status --short:"
    Write-Host $gitStatus
    Add-Summary "  git: snapshot captured"
} else {
    Add-Summary "  git: capture failed"
}
Write-Host ""

# ============================================================================
# Step 4.5: rules promotion proposals (BL-19 Feature B)
# ============================================================================
Write-Host "--- Step 4.5: rules promotion proposals ---"

$readyPatterns = @()
$rulesProposals = New-Object System.Collections.ArrayList   # entries: @{ PatternId; Filename; Path; Confidence; Rationale }
$allPatternsForFocus = Load-AllPatterns
foreach ($p in $allPatternsForFocus) {
    if ($p.Front.Contains('promotion_status') -and [string]$p.Front['promotion_status'] -eq 'ready') {
        $readyPatterns += $p
    }
}

if (@($readyPatterns).Count -eq 0) {
    Add-Summary "  rules proposals: 0 (no ready patterns)"
} elseif ($SkipClaude) {
    Add-Summary "  rules proposals: $(@($readyPatterns).Count) ready patterns (Claude skipped)"
} else {
    if (-not (Test-Path -LiteralPath $RULES_PROPOSALS_DIR)) {
        New-Item -ItemType Directory -Path $RULES_PROPOSALS_DIR -Force | Out-Null
    }
    $sysPromptR = $PROMPTS['rules_proposal_system']
    foreach ($p in $readyPatterns) {
        Write-Host "  Generating proposal for pattern: $($p.PatternId)"
        $patSb = New-Object System.Text.StringBuilder
        [void]$patSb.AppendLine("--- pattern ---")
        [void]$patSb.AppendLine("pattern_id: $($p.PatternId)")
        $pTitle = ""; $pType = ""; $pHits = ""
        if ($p.Front.Contains('title'))     { $pTitle = [string]$p.Front['title'] }
        if ($p.Front.Contains('type'))      { $pType  = [string]$p.Front['type'] }
        if ($p.Front.Contains('hit_count')) { $pHits  = [string]$p.Front['hit_count'] }
        [void]$patSb.AppendLine("title: $pTitle")
        [void]$patSb.AppendLine("type: $pType")
        [void]$patSb.AppendLine("hit_count: $pHits")
        [void]$patSb.AppendLine("body:")
        [void]$patSb.AppendLine($p.Body)

        $userPromptR = $PROMPTS['rules_proposal_user']
        $resp = $null
        try {
            $resp = Invoke-ClaudeCli -SystemPrompt $sysPromptR -Prompt $userPromptR -ExternalContent $patSb.ToString() -TimeoutSec 240 -NoThrow
        } catch {
            Write-Warning "$($PROMPTS['msg_rules_proposal_call_failed']) $_"
            $resp = $null
        }
        if (-not $resp) {
            Write-Warning "  Pattern $($p.PatternId): no response, skipped"
            continue
        }

        $jsonText = $resp.Trim()
        $jsonMatch = [regex]::Match($jsonText, '\{[\s\S]*\}', 'Singleline')
        if ($jsonMatch.Success) { $jsonText = $jsonMatch.Value }
        $parsedR = $null
        try {
            $parsedR = $jsonText | ConvertFrom-Json -ErrorAction Stop
        } catch {
            $head = $resp.Substring(0, [Math]::Min(160, $resp.Length))
            Write-Warning "$($PROMPTS['msg_rules_proposal_json_parse_failed']) $_ (head: $head)"
            continue
        }
        if (-not $parsedR) { continue }

        $fn = ""; $rpath = ""; $rcontent = ""; $rconf = 0.0; $rrationale = ""
        if (@($parsedR.PSObject.Properties.Match('proposed_rule_filename')).Count -gt 0) { $fn = [string]$parsedR.proposed_rule_filename }
        if (@($parsedR.PSObject.Properties.Match('proposed_rule_path')).Count     -gt 0) { $rpath = [string]$parsedR.proposed_rule_path }
        if (@($parsedR.PSObject.Properties.Match('proposed_rule_content')).Count  -gt 0) { $rcontent = [string]$parsedR.proposed_rule_content }
        if (@($parsedR.PSObject.Properties.Match('confidence')).Count             -gt 0) { try { $rconf = [double]$parsedR.confidence } catch { $rconf = 0.0 } }
        if (@($parsedR.PSObject.Properties.Match('rationale')).Count              -gt 0) { $rrationale = [string]$parsedR.rationale }
        if (-not $fn -or -not $rcontent) {
            Write-Warning "  Pattern $($p.PatternId): incomplete response, skipped"
            continue
        }
        # Sanitize filename (ASCII, kebab-case, .md)
        $fn = $fn -replace '[\\/:*?"<>|]', '-'
        if ($fn -notmatch '\.md$') { $fn = "$fn.md" }

        $proposalPath = Join-Path $RULES_PROPOSALS_DIR $fn
        Write-NoBOM $proposalPath $rcontent

        [void]$rulesProposals.Add([pscustomobject]@{
            PatternId   = $p.PatternId
            Filename    = $fn
            TargetPath  = $rpath
            Confidence  = $rconf
            Rationale   = $rrationale
            ProposalPath= $proposalPath
        })
    }
    Add-Summary "  rules proposals: $(@($rulesProposals).Count) (ready patterns: $(@($readyPatterns).Count))"
    if (@($rulesProposals).Count -gt 0) {
        $relDir = $RULES_PROPOSALS_DIR.Substring($VAULT.Length).TrimStart('\','/').Replace('\','/')
        Add-Summary "  Proposals dir: $relDir"
    }
}
Write-Host ""

# ============================================================================
# Step 5: aggregated summary + details report (2-file consolidation)
# ============================================================================
Write-Host "--- Step 5: summary + details report ---"

$summaryHeader = $PROMPTS['summary_header_template'].Replace('{MONTH}', $Month).Replace('{GENERATED_AT}', $nowStamp)
$detailsHeader = $PROMPTS['details_header_template'].Replace('{MONTH}', $Month).Replace('{GENERATED_AT}', $nowStamp)

# Code-fence triple backticks: produced via [char] to keep the script ASCII-safe.
$bt1 = [char]0x60
$bt3 = [string]::new($bt1, 3)

# ---- Read auto-review JSON sidecar (.auto-review-state.json) ----
$autoState         = $null
$autoApprovedCount = 0
$autoUnsortedCount = 0
$autoUserReviewCount = 0
$autoSkippedCount  = 0
$autoTotalCount    = 0
$autoReviewExists  = $false
if (Test-Path -LiteralPath $AUTO_REVIEW_STATE) {
    $autoReviewExists = $true
    try {
        $autoStateText = [System.IO.File]::ReadAllText($AUTO_REVIEW_STATE, [System.Text.Encoding]::UTF8)
        $autoState = $autoStateText | ConvertFrom-Json -ErrorAction Stop
        if ($autoState) {
            if (@($autoState.PSObject.Properties.Match('approved_count')).Count    -gt 0) { $autoApprovedCount   = [int]$autoState.approved_count }
            if (@($autoState.PSObject.Properties.Match('unsorted_count')).Count    -gt 0) { $autoUnsortedCount   = [int]$autoState.unsorted_count }
            if (@($autoState.PSObject.Properties.Match('user_review_count')).Count -gt 0) { $autoUserReviewCount = [int]$autoState.user_review_count }
            if (@($autoState.PSObject.Properties.Match('skipped_count')).Count     -gt 0) { $autoSkippedCount    = [int]$autoState.skipped_count }
            if (@($autoState.PSObject.Properties.Match('total')).Count             -gt 0) { $autoTotalCount      = [int]$autoState.total }
        }
    } catch {
        Write-Warning "  auto-review state JSON parse failed: $_"
        $autoState = $null
    }
}

# ---- BL-37: Read quarantine-review JSON sidecar (.quarantine-review-state.json) ----
$quarantineState        = $null
$qReIngestCount         = 0
$qSensitiveCount        = 0
$qUserReviewCount       = 0
$qSkippedCount          = 0
$qTotalCount            = 0
$quarantineReviewExists = $false
if (Test-Path -LiteralPath $QUARANTINE_REVIEW_STATE) {
    $quarantineReviewExists = $true
    try {
        $qStateText = [System.IO.File]::ReadAllText($QUARANTINE_REVIEW_STATE, [System.Text.Encoding]::UTF8)
        $quarantineState = $qStateText | ConvertFrom-Json -ErrorAction Stop
        if ($quarantineState) {
            if (@($quarantineState.PSObject.Properties.Match('re_ingest_count')).Count   -gt 0) { $qReIngestCount   = [int]$quarantineState.re_ingest_count }
            if (@($quarantineState.PSObject.Properties.Match('sensitive_count')).Count   -gt 0) { $qSensitiveCount  = [int]$quarantineState.sensitive_count }
            if (@($quarantineState.PSObject.Properties.Match('user_review_count')).Count -gt 0) { $qUserReviewCount = [int]$quarantineState.user_review_count }
            if (@($quarantineState.PSObject.Properties.Match('skipped_count')).Count     -gt 0) { $qSkippedCount    = [int]$quarantineState.skipped_count }
            if (@($quarantineState.PSObject.Properties.Match('total')).Count             -gt 0) { $qTotalCount      = [int]$quarantineState.total }
        }
    } catch {
        Write-Warning "  quarantine-review state JSON parse failed: $_"
        $quarantineState = $null
    }
}

# ---- Feature C: focused prompt generation (summary.md top) ----
$focusSection = ""
if (-not $SkipClaude) {
    $focusInputs = New-Object System.Text.StringBuilder
    [void]$focusInputs.AppendLine("=== focus_inputs ===")
    [void]$focusInputs.AppendLine("month: $Month")
    [void]$focusInputs.AppendLine("auto_review_exists: $autoReviewExists")
    [void]$focusInputs.AppendLine("auto_approved_count: $autoApprovedCount")
    [void]$focusInputs.AppendLine("auto_unsorted_count: $autoUnsortedCount")
    [void]$focusInputs.AppendLine("user_review_required_count: $autoUserReviewCount")
    [void]$focusInputs.AppendLine("quarantine_review_exists: $quarantineReviewExists")
    [void]$focusInputs.AppendLine("quarantine_re_ingest_count: $qReIngestCount")
    [void]$focusInputs.AppendLine("quarantine_sensitive_count: $qSensitiveCount")
    [void]$focusInputs.AppendLine("quarantine_user_review_count: $qUserReviewCount")
    [void]$focusInputs.AppendLine("ready_patterns_count: $(@($readyPatterns).Count)")
    [void]$focusInputs.AppendLine("rules_proposals_count: $(@($rulesProposals).Count)")
    if (@($rulesProposals).Count -gt 0) {
        [void]$focusInputs.AppendLine("rules_proposals:")
        foreach ($rp in $rulesProposals) {
            $relProp = $rp.ProposalPath.Substring($VAULT.Length).TrimStart('\','/').Replace('\','/')
            [void]$focusInputs.AppendLine("  - pattern_id: $($rp.PatternId)")
            [void]$focusInputs.AppendLine("    filename: $($rp.Filename)")
            [void]$focusInputs.AppendLine("    target_path: $($rp.TargetPath)")
            [void]$focusInputs.AppendLine("    confidence: $($rp.Confidence)")
            [void]$focusInputs.AppendLine("    rationale: $($rp.Rationale)")
            [void]$focusInputs.AppendLine("    proposal_path: $relProp")
        }
    }
    [void]$focusInputs.AppendLine("needs_review_count: $totalNeedsReview")

    $sysPromptF  = $PROMPTS['review_focus_system']
    $userPromptF = $PROMPTS['review_focus_user'].Replace('{MONTH}', $Month)
    $focusResp = $null
    try {
        $focusResp = Invoke-ClaudeCli -SystemPrompt $sysPromptF -Prompt $userPromptF -ExternalContent $focusInputs.ToString() -TimeoutSec 180 -NoThrow
    } catch {
        Write-Warning "$($PROMPTS['msg_review_focus_call_failed']) $_"
        $focusResp = $null
    }
    if ($focusResp) {
        $focusSection = $focusResp.Trim()
    }
}

# ============================================================================
# Build summary.md (user-facing)
# ============================================================================
$sumSb = New-Object System.Text.StringBuilder
[void]$sumSb.AppendLine($summaryHeader)
if ($focusSection) {
    [void]$sumSb.AppendLine($focusSection)
    [void]$sumSb.AppendLine("")
    [void]$sumSb.AppendLine("---")
    [void]$sumSb.AppendLine("")
}

# user_review_required list (only thing user must inspect)
if ($autoReviewExists -and $autoUserReviewCount -gt 0 -and $autoState) {
    [void]$sumSb.AppendLine($PROMPTS['auto_review_section_user_review_list'])
    [void]$sumSb.AppendLine("")
    [void]$sumSb.AppendLine("| # | Cat | Title | Reason | Path |")
    [void]$sumSb.AppendLine("|---|---|---|---|---|")
    $iU = 1
    foreach ($e in @($autoState.user_review_required)) {
        if (-not $e) { continue }
        $t = ([string]$e.title -replace '\|','\|')
        $r = ([string]$e.reason -replace '\|','\|')
        [void]$sumSb.AppendLine("| $iU | $([string]$e.cat) | $t | $r | $([string]$e.relpath) |")
        $iU++
    }
    [void]$sumSb.AppendLine("")
}

# BL-37: quarantine user_review_required list
if ($quarantineReviewExists -and $qUserReviewCount -gt 0 -and $quarantineState) {
    [void]$sumSb.AppendLine("## quarantine ユーザー確認待ち一覧")
    [void]$sumSb.AppendLine("")
    [void]$sumSb.AppendLine("| # | Detected | FileName | Reason | Path |")
    [void]$sumSb.AppendLine("|---|---|---|---|---|")
    $iQ = 1
    foreach ($e in @($quarantineState.user_review_required)) {
        if (-not $e) { continue }
        $fn = ([string]$e.filename -replace '\|','\|')
        $rs = ([string]$e.reason   -replace '\|','\|')
        $dt = ([string]$e.detected -replace '\|','\|')
        [void]$sumSb.AppendLine("| $iQ | $dt | $fn | $rs | $([string]$e.relpath) |")
        $iQ++
    }
    [void]$sumSb.AppendLine("")
}

# rules-proposals index
if (@($rulesProposals).Count -gt 0) {
    [void]$sumSb.AppendLine($PROMPTS['rules_proposal_index_header'])
    [void]$sumSb.AppendLine("")
    foreach ($rp in $rulesProposals) {
        $relProp = $rp.ProposalPath.Substring($VAULT.Length).TrimStart('\','/').Replace('\','/')
        [void]$sumSb.AppendLine("- [[$($rp.PatternId)]] -> $($rp.TargetPath)$($rp.Filename) (confidence: $($rp.Confidence)) -- $bt1$relProp$bt1")
    }
    [void]$sumSb.AppendLine("")
}

# Execution results
[void]$sumSb.AppendLine($PROMPTS['summary_section_results'])
[void]$sumSb.AppendLine("")
foreach ($l in $summaryLines) {
    [void]$sumSb.AppendLine("- $l")
}
if ($autoReviewExists) {
    [void]$sumSb.AppendLine("- auto-review: total $autoTotalCount (approved $autoApprovedCount / unsorted $autoUnsortedCount / user_review $autoUserReviewCount / skipped $autoSkippedCount)")
}
if ($quarantineReviewExists) {
    [void]$sumSb.AppendLine("- quarantine-review (BL-37): total $qTotalCount (re_ingest $qReIngestCount / sensitive $qSensitiveCount / user_review $qUserReviewCount / skipped $qSkippedCount)")
}
[void]$sumSb.AppendLine("")

# Files index (pointers, no full content here)
[void]$sumSb.AppendLine($PROMPTS['summary_section_files'])
[void]$sumSb.AppendLine("")
$relDetails  = $DETAILS_OUT.Substring($VAULT.Length).TrimStart('\','/').Replace('\','/')
$relPatterns = $PATTERNS_OUT.Substring($VAULT.Length).TrimStart('\','/').Replace('\','/')
[void]$sumSb.AppendLine("- details (証跡): $bt1$relDetails$bt1")
[void]$sumSb.AppendLine("- $($PROMPTS['summary_label_patterns']): $bt1$relPatterns$bt1")
if ($autoReviewExists) {
    $relState = $AUTO_REVIEW_STATE.Substring($VAULT.Length).TrimStart('\','/').Replace('\','/')
    [void]$sumSb.AppendLine("- auto-review state (JSON): $bt1$relState$bt1")
}
if ($quarantineReviewExists) {
    $relQState = $QUARANTINE_REVIEW_STATE.Substring($VAULT.Length).TrimStart('\','/').Replace('\','/')
    [void]$sumSb.AppendLine("- quarantine-review state (JSON, BL-37): $bt1$relQState$bt1")
}
[void]$sumSb.AppendLine("")
[void]$sumSb.AppendLine("---")
[void]$sumSb.AppendLine("")
[void]$sumSb.AppendLine($PROMPTS['summary_footer'])

Write-NoBOM $SUMMARY_OUT $sumSb.ToString()
Write-Host "  Summary (user-facing): $SUMMARY_OUT"

# ============================================================================
# Build details.md (audit trail)
# ============================================================================
$detSb = New-Object System.Text.StringBuilder
[void]$detSb.AppendLine($detailsHeader)

# auto-review full breakdown
if ($autoReviewExists -and $autoState) {
    [void]$detSb.AppendLine($PROMPTS['details_section_auto_review_full'])
    [void]$detSb.AppendLine("")
    [void]$detSb.AppendLine("- $($PROMPTS['auto_review_label_total']): $autoTotalCount")
    [void]$detSb.AppendLine("- $($PROMPTS['auto_review_label_approved']): $autoApprovedCount")
    [void]$detSb.AppendLine("- $($PROMPTS['auto_review_label_unsorted']): $autoUnsortedCount")
    [void]$detSb.AppendLine("- $($PROMPTS['auto_review_label_user_review']): $autoUserReviewCount")
    [void]$detSb.AppendLine("- $($PROMPTS['auto_review_label_skipped']): $autoSkippedCount")
    [void]$detSb.AppendLine("")

    # approved list
    [void]$detSb.AppendLine($PROMPTS['auto_review_section_approved_list'])
    [void]$detSb.AppendLine("")
    if ($autoApprovedCount -eq 0) {
        [void]$detSb.AppendLine("(none)")
    } else {
        [void]$detSb.AppendLine("| # | Cat | Title | Reason | Path |")
        [void]$detSb.AppendLine("|---|---|---|---|---|")
        $iA = 1
        foreach ($e in @($autoState.approved)) {
            if (-not $e) { continue }
            $t = ([string]$e.title -replace '\|','\|')
            $r = ([string]$e.reason -replace '\|','\|')
            [void]$detSb.AppendLine("| $iA | $([string]$e.cat) | $t | $r | $([string]$e.relpath) |")
            $iA++
        }
    }
    [void]$detSb.AppendLine("")

    # unsorted list
    [void]$detSb.AppendLine($PROMPTS['auto_review_section_unsorted_list'])
    [void]$detSb.AppendLine("")
    if ($autoUnsortedCount -eq 0) {
        [void]$detSb.AppendLine("(none)")
    } else {
        [void]$detSb.AppendLine("| # | Cat | Title | Reason | Path |")
        [void]$detSb.AppendLine("|---|---|---|---|---|")
        $iN = 1
        foreach ($e in @($autoState.unsorted)) {
            if (-not $e) { continue }
            $t = ([string]$e.title -replace '\|','\|')
            $r = ([string]$e.reason -replace '\|','\|')
            [void]$detSb.AppendLine("| $iN | $([string]$e.cat) | $t | $r | $([string]$e.relpath) |")
            $iN++
        }
    }
    [void]$detSb.AppendLine("")
}

# BL-37: quarantine-review full breakdown
if ($quarantineReviewExists -and $quarantineState) {
    [void]$detSb.AppendLine("## quarantine-review 全件証跡 (BL-37)")
    [void]$detSb.AppendLine("")
    [void]$detSb.AppendLine("- quarantine 総数: $qTotalCount")
    [void]$detSb.AppendLine("- 再 ingest 推奨（誤検出）: $qReIngestCount")
    [void]$detSb.AppendLine("- 機密確定（削除推奨）: $qSensitiveCount")
    [void]$detSb.AppendLine("- ユーザー確認待ち: $qUserReviewCount")
    [void]$detSb.AppendLine("- 判定スキップ: $qSkippedCount")
    [void]$detSb.AppendLine("")

    [void]$detSb.AppendLine("### 再 ingest 推奨ファイル（raw/inbox/ に戻し済み）")
    [void]$detSb.AppendLine("")
    if ($qReIngestCount -eq 0) {
        [void]$detSb.AppendLine("(none)")
    } else {
        [void]$detSb.AppendLine("| # | Detected | FileName | Reason |")
        [void]$detSb.AppendLine("|---|---|---|---|")
        $iQR = 1
        foreach ($e in @($quarantineState.re_ingest_recommended)) {
            if (-not $e) { continue }
            $fn = ([string]$e.filename -replace '\|','\|')
            $rs = ([string]$e.reason   -replace '\|','\|')
            $dt = ([string]$e.detected -replace '\|','\|')
            [void]$detSb.AppendLine("| $iQR | $dt | $fn | $rs |")
            $iQR++
        }
    }
    [void]$detSb.AppendLine("")

    [void]$detSb.AppendLine("### 機密確定ファイル（raw/.quarantine-archive/ に退避済み）")
    [void]$detSb.AppendLine("")
    if ($qSensitiveCount -eq 0) {
        [void]$detSb.AppendLine("(none)")
    } else {
        [void]$detSb.AppendLine("| # | Detected | FileName | Reason |")
        [void]$detSb.AppendLine("|---|---|---|---|")
        $iQS = 1
        foreach ($e in @($quarantineState.confirmed_sensitive)) {
            if (-not $e) { continue }
            $fn = ([string]$e.filename -replace '\|','\|')
            $rs = ([string]$e.reason   -replace '\|','\|')
            $dt = ([string]$e.detected -replace '\|','\|')
            [void]$detSb.AppendLine("| $iQS | $dt | $fn | $rs |")
            $iQS++
        }
    }
    [void]$detSb.AppendLine("")
}

# needs_review full table
$nrHeader = $PROMPTS['needs_review_section_header_template'].Replace('{MONTH}', $Month).Replace('{TOTAL}', [string]$totalNeedsReview)
[void]$detSb.AppendLine($nrHeader)
[void]$detSb.AppendLine("")
[void]$detSb.AppendLine($needsReviewTable.ToString().TrimEnd())
[void]$detSb.AppendLine("")

# lint
[void]$detSb.AppendLine($PROMPTS['details_section_lint'])
[void]$detSb.AppendLine("")
[void]$detSb.AppendLine($bt3)
[void]$detSb.AppendLine($lintOutput.TrimEnd())
[void]$detSb.AppendLine($bt3)
[void]$detSb.AppendLine("")

# git log
[void]$detSb.AppendLine($PROMPTS['details_section_gitlog'])
[void]$detSb.AppendLine("")
[void]$detSb.AppendLine($bt3)
[void]$detSb.AppendLine($gitLog.TrimEnd())
[void]$detSb.AppendLine($bt3)
[void]$detSb.AppendLine("")

# git status
[void]$detSb.AppendLine($PROMPTS['details_section_gitstatus'])
[void]$detSb.AppendLine("")
[void]$detSb.AppendLine($bt3)
[void]$detSb.AppendLine($gitStatus.TrimEnd())
[void]$detSb.AppendLine($bt3)
[void]$detSb.AppendLine("")

Write-NoBOM $DETAILS_OUT $detSb.ToString()
Write-Host "  Details (audit trail): $DETAILS_OUT"
Write-Host ""

# ---- Append to log.md ----
$logLine = "$todayStr | periodic-review | $Month $($PROMPTS['log_label_executed']) (needs_review: $totalNeedsReview, feedback: $(@($feedbackFiles).Count))"
if (Test-Path -LiteralPath $LOG_FILE) {
    Append-NoBOM $LOG_FILE ($logLine + "`n")
}

Write-Host "=== periodic-review.ps1 done ==="
exit 0
