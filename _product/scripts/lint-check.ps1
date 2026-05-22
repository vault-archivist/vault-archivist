<#
.SYNOPSIS
    Vault ヘルスチェックと -LiteralPath 利用状況の自動監査
.DESCRIPTION
    ゾーン別ファイル数、フロントマター品質、quarantine 状態を確認し、
    -LiteralPath 未使用の潜在的バグを _product/scripts/*.ps1 と
    _product/modules/*/scripts/*.ps1 から検出する。
    旧パス文字列残存検出も実施する。
    手動起動バッチ前提（RemoteSigned 前提、-ExecutionPolicy Bypass 不使用）。
    想定起動頻度: 週1回程度または必要時に手動で実行
.NOTES
    Author: Vault Archivist Project
    Created: 2026-04-20
    Run policy: RemoteSigned 前提（Bypass を使わない）
#>

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$VAULT = Join-Path $env:USERPROFILE "Obsidian-Top"

function Count-Files([string]$Path) {
    if (-not (Test-Path -LiteralPath $Path)) { return 0 }
    # Force array context to handle single-file case under Set-StrictMode (.Count fix, 2026-04-27)
    return @(Get-ChildItem -LiteralPath $Path -Recurse -File -ErrorAction SilentlyContinue).Count
}

Write-Host "=== Vault Health Check: $(Get-Date -Format 'yyyy-MM-dd HH:mm') ==="
Write-Host ""

Write-Host "--- File counts by zone ---"
$zones = [ordered]@{
    "raw/inbox"       = "raw\inbox"
    "raw/archive"     = "raw\archive"
    "raw/.quarantine" = "raw\.quarantine"
    "wiki/atomic"     = "wiki\atomic"
    "wiki/_unsorted"  = "wiki\_unsorted"
    "output"          = "output"
    "workspace"       = "workspace"
}
foreach ($z in $zones.GetEnumerator()) {
    $n = Count-Files (Join-Path $VAULT $z.Value)
    Write-Host ("  {0,-22} {1,4} files" -f $z.Key, $n)
}

Write-Host ""
Write-Host "--- wiki/atomic by classification ---"
foreach ($sub in @("analysis","decisions","insights")) {
    $n = Count-Files (Join-Path $VAULT "wiki\atomic\$sub")
    Write-Host ("  {0,-15} {1,4} pages" -f $sub, $n)
}

Write-Host ""
Write-Host "--- Frontmatter quality check ---"
$wikiFiles = Get-ChildItem -LiteralPath (Join-Path $VAULT "wiki\atomic") -Recurse -Filter "*.md" -ErrorAction SilentlyContinue
$noFM = @(); $needsReview = @(); $lowConf = @()

foreach ($f in $wikiFiles) {
    $c = [System.IO.File]::ReadAllText($f.FullName, [System.Text.Encoding]::UTF8)
    if (-not $c) { continue }
    if ($c -notmatch '^---') {
        $noFM += $f.Name
    } else {
        if ($c -match 'review_status:\s*needs_review') { $needsReview += $f.Name }
        if ($c -match 'confidence:\s*([\d.]+)' -and [double]$matches[1] -lt 0.5) { $lowConf += $f.Name }
    }
}
Write-Host ("  No frontmatter:  {0}" -f $noFM.Count)
if ($noFM) { $noFM | ForEach-Object { Write-Host "    [NG] $_" } }
Write-Host ("  Needs review:    {0}" -f $needsReview.Count)
Write-Host ("  Low confidence:  {0}" -f $lowConf.Count)

$qCount = Count-Files (Join-Path $VAULT "raw\.quarantine")
if ($qCount -gt 0) {
    Write-Host ""
    Write-Host "  [ACTION REQUIRED] $qCount file(s) in quarantine:"
    Get-ChildItem -LiteralPath (Join-Path $VAULT "raw\.quarantine") -File |
        ForEach-Object { Write-Host "    - $($_.Name)" }
}

$inboxCount = Count-Files (Join-Path $VAULT "raw\inbox")
if ($inboxCount -gt 10) {
    Write-Host ""
    Write-Host "  [WARNING] $inboxCount files backlogged in inbox. Run ingest-batch.ps1."
}

Write-Host ""
Write-Host "--- Recent log (last 5 lines) ---"
$logFile = Join-Path $VAULT "log.md"
if (Test-Path -LiteralPath $logFile) {
    Get-Content -LiteralPath $logFile -Encoding UTF8 -Tail 5 | ForEach-Object { Write-Host "  $_" }
} else {
    Write-Host "  log.md not found"
}

Write-Host ""
Write-Host "--- LiteralPath usage scan (BL-11) ---"
# Detects PowerShell cmdlets where -Path is explicitly passed but -LiteralPath is not used.
# Targets path-sensitive cmdlets that interpret PowerShell wildcards (*, ?, [, ]).
# Scope: _product/scripts/*.ps1 + _product/modules/*/scripts/*.ps1 (excludes lint-check.ps1 itself)
# Strategy: regex-based detection. Conservative rule (zero false positives by design):
#   - Flag only when the cmdlet is invoked with an explicit -Path parameter without -LiteralPath.
#   - Skip comment lines (lines starting with optional whitespace + '#').
#   - Skip lines where the cmdlet appears inside a quoted string (heuristic: line is fully a string).
#   - Bare positional usage (`Test-Path $var`) is NOT flagged here because existing scripts
#     intentionally use this style for trusted internal paths. Reviewer-driven AST analysis
#     for full coverage is deferred (see _planning/specs/06-backlog.md BL-11).
$targetCmdlets = @(
    'Get-FileHash', 'Test-Path', 'Move-Item', 'Remove-Item',
    'Get-ChildItem', 'Get-Content', 'Set-Content'
)
$selfName     = "lint-check.ps1"
$lintFiles = @()
$lintDirs = @(
    (Join-Path $VAULT "_product\scripts"),
    (Join-Path $VAULT "_product\modules\ingest\scripts"),
    (Join-Path $VAULT "_product\modules\wikilink\scripts"),
    (Join-Path $VAULT "_product\modules\atomic-to-systemic\scripts"),
    (Join-Path $VAULT "_product\modules\output-mgmt\scripts"),
    (Join-Path $VAULT "_product\modules\obsidian-comments\scripts"),
    (Join-Path $VAULT "_product\modules\rules-mirror\win"),
    (Join-Path $VAULT "_product\modules\periodic-review\scripts")
)
foreach ($dir in $lintDirs) {
    if (Test-Path -LiteralPath $dir) {
        $found = Get-ChildItem -LiteralPath $dir -Filter "*.ps1" -File -ErrorAction SilentlyContinue |
                 Where-Object { $_.Name -ne $selfName }
        if ($found) { $lintFiles += $found }
    }
}

function Test-LiteralPathUsage {
    param(
        [System.IO.FileInfo]$File,
        [string[]]$Cmdlets
    )
    $hits = @()
    $fileLines = [System.IO.File]::ReadAllLines($File.FullName, [System.Text.Encoding]::UTF8)
    for ($i = 0; $i -lt $fileLines.Length; $i++) {
        $line = $fileLines[$i]
        # Skip comment-only lines
        if ($line -match '^\s*#') { continue }
        # Skip empty lines
        if ($line -match '^\s*$') { continue }
        # Same-line suppression: lines marked `# lint:wildcard-ok` are intentional wildcards
        # (e.g., glob expansion in path discovery scripts). Document the reason in the comment.
        if ($line -match '#\s*lint:wildcard-ok\b') { continue }
        # Strip quoted string literals so cmdlet names inside strings don't match.
        $stripped = $line -replace '"[^"]*"', '""' -replace "'[^']*'", "''"
        # Other path-related cmdlets that we should not attribute to the target cmdlet.
        $otherCmdlets = @('Join-Path','Split-Path','Resolve-Path','Convert-Path',
                          'New-Item','Out-File','Add-Content','Copy-Item',
                          'Rename-Item','Import-Csv','Export-Csv','Where-Object',
                          'ForEach-Object','Select-Object','Sort-Object')
        $allCmdletNames = $Cmdlets + $otherCmdlets
        $boundaryAlt = ($allCmdletNames | ForEach-Object { [regex]::Escape($_) }) -join '|'
        foreach ($cmd in $Cmdlets) {
            $cmdPattern = '(?i)(?<![\w-])' + [regex]::Escape($cmd) + '\b'
            if ($stripped -notmatch $cmdPattern) { continue }
            # For each occurrence of the cmdlet, examine the segment from the cmdlet
            # up to (but not including) the next cmdlet name on the same line, or to
            # a statement terminator (|, ;, closing paren that matches the call, EOL).
            $rxAll = [regex]::Matches($stripped, $cmdPattern)
            foreach ($m in $rxAll) {
                $startIdx = $m.Index + $m.Length
                # Find boundary: next cmdlet name OR pipe/semicolon
                $remainder = $stripped.Substring($startIdx)
                $boundaryMatch = [regex]::Match($remainder, '(?i)(?<![\w-])(' + $boundaryAlt + ')\b|[\|;]')
                $segment = if ($boundaryMatch.Success) { $remainder.Substring(0, $boundaryMatch.Index) } else { $remainder }
                if ($segment -match '(?i)(?<![\w-])-Path\b' -and $segment -notmatch '(?i)(?<![\w-])-LiteralPath\b') {
                    $hits += [pscustomobject]@{
                        File    = $File.Name
                        Line    = $i + 1
                        Cmdlet  = $cmd
                        Content = $line.Trim()
                    }
                }
            }
        }
    }
    return $hits
}

$totalHits = @()
foreach ($lf in $lintFiles) {
    $h = Test-LiteralPathUsage -File $lf -Cmdlets $targetCmdlets
    if ($h) { $totalHits += $h }
}

if ($totalHits.Count -eq 0) {
    Write-Host "  [OK] No -LiteralPath issues detected in $($lintFiles.Count) script(s)."
} else {
    Write-Host ("  [WARN] {0} potential -LiteralPath issue(s) found:" -f $totalHits.Count)
    foreach ($h in $totalHits) {
        Write-Host ("    {0}:{1} [{2}] {3}" -f $h.File, $h.Line, $h.Cmdlet, $h.Content)
        Write-Host ("      -> recommend: replace -Path with -LiteralPath to avoid wildcard interpretation")
    }
}

Write-Host ""
Write-Host "--- Stale path detection ---"
# Detects references to old paths (_system/, scripts/os/, templates/) that should
# have been migrated to _product/_instance/_planning/_onboarding/evolution/.
# Scope: active product/instance/planning/onboarding files (NOT log.md, NOT archives,
# NOT historical workspace memos, NOT raw/archive, NOT .obsidian plugin code).
$stalePatterns = @(
    @{ Name = '_system/';                Regex = '_system[\\/]' },
    @{ Name = 'scripts/os/win or scripts\os\win';  Regex = 'scripts[\\/]os[\\/]win' },
    @{ Name = 'scripts/os/mac or scripts\os\mac';  Regex = 'scripts[\\/]os[\\/]mac' },
    @{ Name = 'scripts/modules';         Regex = 'scripts[\\/]modules[\\/]' },
    @{ Name = 'templates/ (root)';       Regex = '(?<![\w/])templates[\\/]' }
)
$staleScanRoots = @(
    (Join-Path $VAULT '_product'),
    (Join-Path $VAULT '_instance'),
    (Join-Path $VAULT '_planning'),
    (Join-Path $VAULT '_onboarding'),
    (Join-Path $VAULT 'evolution')
)
$staleExcludeDirs = @(
    '_planning\archive',
    'evolution\feedback'   # historical FB logs, may reference old paths
)
$staleExcludeFiles = @('progress-overnight-2026-04-27.md', 'progress-step0-3.md')
$rootGlobs = @('CLAUDE.md', '_sort.md', 'index.md',
               'run-comment-scan.bat','run-gateway.bat','run-git-commit.bat','run-ingest.bat',
               'run-lint.bat','run-output.bat','run-rules-mirror.bat','run-wikilink.bat',
               'run-atomic-to-systemic.bat',
               'setup-windows.bat','setup-mac.command')
$staleHits = @()
$scanFiles = @()
foreach ($r in $staleScanRoots) {
    if (-not (Test-Path -LiteralPath $r)) { continue }
    $scanFiles += Get-ChildItem -LiteralPath $r -Recurse -File -Include *.md,*.ps1,*.sh,*.txt,*.bat,*.command,*.lua,*.plist,*.py,*.json,*.css -ErrorAction SilentlyContinue
}
foreach ($g in $rootGlobs) {
    $p = Join-Path $VAULT $g
    if (Test-Path -LiteralPath $p) { $scanFiles += Get-Item -LiteralPath $p }
}
foreach ($f in $scanFiles) {
    $rel = $f.FullName.Substring($VAULT.Length).TrimStart('\','/')
    $skip = $false
    foreach ($ex in $staleExcludeDirs) { if ($rel.StartsWith($ex, [StringComparison]::OrdinalIgnoreCase)) { $skip = $true; break } }
    if ($skip) { continue }
    if ($staleExcludeFiles -contains $f.Name) { continue }
    # Skip the lint-check itself (this file contains the patterns as data)
    if ($f.Name -eq $selfName) { continue }
    $text = $null
    try { $text = [System.IO.File]::ReadAllText($f.FullName, [System.Text.Encoding]::UTF8) } catch { continue }
    if (-not $text) { continue }
    $lines = $text -split "`r?`n"
    for ($i = 0; $i -lt $lines.Length; $i++) {
        $line = $lines[$i]
        foreach ($pat in $stalePatterns) {
            if ($line -match $pat.Regex) {
                $staleHits += [pscustomobject]@{
                    File    = $rel
                    Line    = $i + 1
                    Pattern = $pat.Name
                    Content = $line.Trim()
                }
            }
        }
    }
}
if ($staleHits.Count -eq 0) {
    Write-Host "  [OK] No stale path strings detected."
} else {
    Write-Host ("  [WARN] {0} stale path reference(s) found:" -f $staleHits.Count)
    foreach ($h in $staleHits) {
        Write-Host ("    {0}:{1} [{2}] {3}" -f $h.File, $h.Line, $h.Pattern, $h.Content)
    }
}

Write-Host ""
Write-Host "Health check complete."
exit 0
