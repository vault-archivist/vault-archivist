<#
.SYNOPSIS
    Aggregate wiki/atomic/* and propose chapter files + _MOC.md.suggested into wiki/systemic/{domain}/.proposals/.
.DESCRIPTION
    Plan-D D-6 implementation (full 4-domain rollout).
    Classifies atomic notes into domains (KW first-pass -> Claude CLI fallback for ambiguous cases),
    and writes the following into wiki/systemic/{domain}/.proposals/ for the target domain(s):
      - _MOC.md.suggested        : same frontmatter as existing _MOC.md (tags: [domain, moc]),
                                   atomic links grouped by chapter
                                   (D-6: appended _unsorted_atomic section listing low-conf / no-domain notes)
      - (旧仕様の per-chapter {NN}_{name}.md.suggested は v6.0 案 A で廃止。
         章本文は synthesize バッチが wiki/systemic/{domain}/{NN}_{name}.md に直接配置)
      - _assignment.json         : per-atomic decision record (domain x chapter x confidence x reason)

    The existing wiki/systemic/{domain}/_MOC.md and chapter files are NEVER modified.
    Rollback: Remove-Item -Recurse wiki/systemic/{domain}/.proposals/ .

    All Japanese strings are loaded from atomic-to-systemic-keywords.txt at runtime to avoid
    PowerShell 5.1 (Windows PowerShell, ja-JP) Shift-JIS source-file decoding issues
    (same approach as ingest-batch.ps1 + keywords.txt).

    D-6 changes (2026-05-01):
    - ASCII-only keywords matched with word-boundary regex (\bAI\b) to prevent false positives
      such as "AI" hitting "kyosai" / "available" / "main" / etc.
    - domain-exclude:<dom>:kw1|kw2 lines reduce that domain's score when exclusion KWs hit.
    - -Domain all switch: run all 4 domains in one go (ai / career-development / core-skills / project-management).
    - _unsorted_atomic category: notes with no domain hit (or sub-threshold) are listed in
      _MOC.md.suggested footer for visibility.
    - When -Domain all, also writes evolution/patterns/{YYYY-MM}_新ドメイン候補.md summarizing
      unsorted notes for F-C1g (new-domain proposal batch) preliminary input.

.PARAMETER DryRun
    Print classification result to stdout. Do not write any proposal files.
.PARAMETER Domain
    Target domain. Default: ai. Use 'all' to run all 4 domains.
.PARAMETER OnlyMOC
    [v6.0 互換性のために残置、no-op]
    旧仕様では per-chapter ファイル生成をスキップするスイッチだったが、
    v6.0 案 A で章スタブ生成自体が廃止されたため現状常に no-op。
.PARAMETER NoClaude
    Disable Claude CLI fallback for ambiguous KW cases. Use to avoid consuming Max plan quota.

.EXAMPLE
    .\atomic-to-systemic-batch.ps1 -DryRun -Domain ai -NoClaude

.EXAMPLE
    .\atomic-to-systemic-batch.ps1 -Domain all

.EXAMPLE
    .\atomic-to-systemic-batch.ps1 -Domain all -DryRun -NoClaude

.NOTES
    Author: Vault Archivist Project (Windows Claude)
    Created: 2026-05-01
    Updated: 2026-05-04 (D-6 4-domain rollout)
    Run policy: RemoteSigned (no -ExecutionPolicy Bypass in script body).
#>
[CmdletBinding()]
param(
    [switch]$DryRun,
    [ValidateSet('ai','career-development','core-skills','project-management','all')]
    [string]$Domain = 'ai',
    [switch]$OnlyMOC,
    [switch]$NoClaude
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

# --- Paths ---
# $SCRIPTS is derived from $PSScriptRoot so the script works both in the main vault
# and in git worktrees (where the vault root differs from C:\Users\.\Obsidian-Top).
$SCRIPTS     = $PSScriptRoot
# _product/modules/atomic-to-systemic/scripts -> _product/modules/atomic-to-systemic
#   -> _product/modules -> _product -> vault root (4 levels up)
$VAULT       = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $SCRIPTS)))
$SHARED      = Join-Path $VAULT "_product\scripts"
$WIKI_ATOMIC = Join-Path $VAULT "wiki\atomic"
$WIKI_SYS    = Join-Path $VAULT "wiki\systemic"
$LOG_FILE    = Join-Path $VAULT "log.md"
# v6.0: ドメイン定義は _instance/ 側に移行 (採用者が編集する Markdown ファイル)
$DOMAINS_FILE = Join-Path $VAULT "_instance\modules\atomic-to-systemic\systemic-domains.md"
# msg は配布物として _product/ 配下を維持 (採用者は触らない内部 i18n リソース)
$MSG_FILE    = Join-Path $VAULT "_product\modules\atomic-to-systemic\messages\new-domain-messages.txt"
$EVO_PATTERNS = Join-Path $VAULT "evolution\patterns"

# --- 自動採用閾値 (案 A、spec _planning/specs/01-overview.md §4.2.3) ---
# 信頼度がこの閾値以上の atomic のみ章割当を確定（_assignment.json に Chapter フィールド設定）。
# 閾値未満は Chapter=null として _unsorted_atomic に集約され、後段 synthesize の対象から外れる。
$AUTO_ADOPT_THRESHOLD = 0.8

# Load common helper
. (Join-Path $SHARED "Invoke-ClaudeCli.ps1")

# --- I/O helpers ---
function Write-NoBOM([string]$Path, [string]$Content) {
    [System.IO.File]::WriteAllText($Path, $Content, [System.Text.UTF8Encoding]::new($false))
}
function Append-NoBOM([string]$Path, [string]$Content) {
    [System.IO.File]::AppendAllText($Path, $Content, [System.Text.UTF8Encoding]::new($false))
}

# Detect if a keyword is ASCII-only (then we should use word-boundary regex).
function Test-AsciiOnly([string]$s) {
    if ([string]::IsNullOrEmpty($s)) { return $false }
    foreach ($c in $s.ToCharArray()) {
        if ([int]$c -gt 127) { return $false }
    }
    return $true
}

# Build a regex pattern for a single keyword.
#   ASCII-only -> word-boundary (\b...\b)
#   contains CJK -> escaped substring (PowerShell IgnoreCase substring)
function Get-KwPattern([string]$kw) {
    $esc = [regex]::Escape($kw)
    if (Test-AsciiOnly $kw) {
        return "\b$esc\b"
    }
    return $esc
}

# Count regex matches for a list of keywords against a haystack.
function Count-KwHits([string]$haystack, $kwList) {
    $total = 0
    if (-not $kwList) { return 0 }
    foreach ($kw in $kwList) {
        if ([string]::IsNullOrEmpty($kw)) { continue }
        $pat = Get-KwPattern $kw
        $m = [regex]::Matches($haystack, $pat, 'IgnoreCase')
        $total += $m.Count
    }
    return $total
}

# --- Load domain definitions from _instance/ Markdown file (v6.0 採用者編集形式) ---
# 旧 _product/modules/atomic-to-systemic/keywords/atomic-to-systemic-keywords.txt (独自 txt 形式) は廃止。
# 採用者は _instance/modules/atomic-to-systemic/systemic-domains.md (Markdown) を編集する。
# msg は _product/modules/atomic-to-systemic/messages/new-domain-messages.txt から別途ロード。

$DomainKeywords  = @{}   # domain-name -> @(kw, kw, ...)
$DomainExcludes  = @{}   # domain-name -> @(kw, kw, ...)
$ChapterKeywords = @{}   # "domain/NN"  -> @(kw, kw, ...)
$ChapterNames    = @{}   # "domain/NN"  -> display name
$Messages        = @{}   # msg-id -> text

# --- Parse systemic-domains.md (Markdown with H2 sections + table) ---
function Parse-SystemicDomains([string]$FilePath) {
    if (-not (Test-Path $FilePath)) { return }
    $lines = [System.IO.File]::ReadAllLines($FilePath, [System.Text.Encoding]::UTF8)
    $currentDomain = ""
    $inChapters = $false
    foreach ($line in $lines) {
        # New domain section
        if ($line -match '^##\s*ドメイン:\s*(.+?)\s*$') {
            $currentDomain = $matches[1].Trim()
            $inChapters = $false
            continue
        }
        # 分類キーワード (classification keywords)
        if ($line -match '^-\s*\*\*分類キーワード\*\*:\s*(.+)$' -and $currentDomain) {
            $kws = $matches[1] -split ',\s*' | ForEach-Object { $_.Trim() } | Where-Object { $_ }
            $DomainKeywords[$currentDomain] = @($kws)
            continue
        }
        # 除外キーワード (exclude keywords)
        if ($line -match '^-\s*\*\*除外キーワード\*\*:\s*(.+)$' -and $currentDomain) {
            $kws = $matches[1] -split ',\s*' | ForEach-Object { $_.Trim() } | Where-Object { $_ }
            $DomainExcludes[$currentDomain] = @($kws)
            continue
        }
        # Chapters table section start
        if ($line -match '^###\s*章構成') {
            $inChapters = $true
            continue
        }
        # New ## section ends chapter table
        if ($line -match '^##\s') {
            $inChapters = $false
        }
        # Chapter table row: | NN | name | kw1, kw2, ... |
        if ($inChapters -and $currentDomain -and $line -match '^\|\s*(\d+)\s*\|\s*([^|]+?)\s*\|\s*([^|]+?)\s*\|') {
            $num = $matches[1]
            $chName = $matches[2].Trim()
            $kwsStr = $matches[3].Trim()
            $kws = $kwsStr -split ',\s*' | ForEach-Object { $_.Trim() } | Where-Object { $_ }
            $key = "$currentDomain/$num"
            $ChapterNames[$key] = $chName
            $ChapterKeywords[$key] = @($kws)
        }
    }
}

# --- Parse messages file (B 方式: kind:id:value, msg only) ---
function Parse-Messages([string]$FilePath) {
    if (-not (Test-Path $FilePath)) { return }
    $lines = [System.IO.File]::ReadAllLines($FilePath, [System.Text.Encoding]::UTF8)
    foreach ($line in $lines) {
        if ([string]::IsNullOrWhiteSpace($line)) { continue }
        if ($line.TrimStart().StartsWith("#")) { continue }
        $parts = $line.Split(":", 3)
        if ($parts.Count -lt 3) { continue }
        if ($parts[0].Trim() -eq "msg") {
            $Messages[$parts[1].Trim()] = $parts[2]
        }
    }
}

if (-not (Test-Path $DOMAINS_FILE)) {
    Write-Warning "Domain definitions file not found: $DOMAINS_FILE"
    Write-Warning "ドメイン未定義です。`D-new-domain-suggester` でドメイン候補を提案・採用してください。"
    Write-Host "atomic-to-systemic-batch: nothing to do (no domains defined)"
    exit 0
}

Parse-SystemicDomains $DOMAINS_FILE
Parse-Messages $MSG_FILE

if ($DomainKeywords.Count -eq 0) {
    Write-Warning "No domains defined in $DOMAINS_FILE"
    Write-Warning "ドメイン定義が 0 件です。`D-new-domain-suggester` でドメイン候補を提案・採用してください。"
    Write-Host "atomic-to-systemic-batch: nothing to do (no domains defined)"
    exit 0
}

function M([string]$id, [string]$fallback = "") {
    if ($Messages.ContainsKey($id)) { return $Messages[$id] }
    return $fallback
}

# Build chapter list per domain (sorted by NN). Emit each chapter as a separate
# pipeline item so the caller's @() wrapping yields a flat array of PSCustomObjects.
function Get-ChaptersForDomain([string]$dom) {
    $keys = $ChapterKeywords.Keys | Where-Object { $_ -like "$dom/*" } | Sort-Object
    foreach ($k in $keys) {
        $num = $k.Split("/")[1]
        $name = $ChapterNames[$k]
        if (-not $name) { $name = "ch$num" }
        [PSCustomObject]@{
            Num      = $num
            Name     = $name
            Keywords = $ChapterKeywords[$k]
            Key      = "${num}_${name}"
        }
    }
}

# --- Atomic note enumeration & metadata extraction ---
# Emits one PSCustomObject per atomic file so the caller's @() collects them flat.
function Get-AtomicNotes {
    $subs = @('analysis','decisions','insights')
    foreach ($sub in $subs) {
        $dir = Join-Path $WIKI_ATOMIC $sub
        if (-not (Test-Path $dir)) { continue }
        $files = Get-ChildItem -LiteralPath $dir -Filter "*.md" -File -ErrorAction SilentlyContinue
        foreach ($f in $files) {
            $raw = [System.IO.File]::ReadAllText($f.FullName, [System.Text.Encoding]::UTF8)
            $title    = $null
            $tags     = @()
            $fmDomain = $null
            $body     = $raw
            if ($raw -match '(?s)^\s*---\r?\n(.*?)\r?\n---') {
                $fm = $matches[1]
                if ($fm -match '(?m)^title:\s*(.+?)\s*$')  { $title    = $matches[1].Trim() }
                if ($fm -match '(?m)^domain:\s*(.+?)\s*$') { $fmDomain = $matches[1].Trim() }
                if ($fm -match '(?m)^tags:\s*\[(.*?)\]') {
                    $tagStr = $matches[1]
                    $tags = $tagStr -split ',' | ForEach-Object { $_.Trim().Trim('"').Trim("'") } | Where-Object { $_ }
                }
                $body = $raw -replace '(?s)^\s*---\r?\n.*?\r?\n---\r?\n?', ''
            }
            if (-not $title) {
                if ($body -match '(?m)^# (.+)') { $title = $matches[1].Trim() }
            }
            if (-not $title) {
                $title = [System.IO.Path]::GetFileNameWithoutExtension($f.Name) -replace '^\d{4}-\d{2}-\d{2}_', ''
            }
            $stem = [System.IO.Path]::GetFileNameWithoutExtension($f.Name)
            $excerpt = if ($body.Length -gt 800) { $body.Substring(0, 800) } else { $body }

            [PSCustomObject]@{
                Path     = $f.FullName
                Sub      = $sub
                Stem     = $stem
                Title    = $title
                Tags     = $tags
                FmDomain = $fmDomain
                Excerpt  = $excerpt
                FullText = $title + "`n" + $body
            }
        }
    }
}

# --- KW-based domain first-pass classification (D-6: word-boundary + excludes) ---
function Get-DomainByKW($note) {
    # Frontmatter `domain:` field takes priority when it points to a known domain.
    # However, frontmatter `domain: null` (literal text) is treated as unset.
    if ($note.FmDomain `
        -and ($note.FmDomain -ne 'null') `
        -and $DomainKeywords.ContainsKey($note.FmDomain)) {
        return [PSCustomObject]@{
            Domains    = @($note.FmDomain)
            Method     = 'fm'
            Reason     = "frontmatter domain=$($note.FmDomain)"
            Confidence = 1.0
            HitDetail  = ""
        }
    }
    $haystack = $note.FullText
    $hits = @{}
    $detailParts = @()
    foreach ($d in $DomainKeywords.Keys) {
        $count = Count-KwHits $haystack $DomainKeywords[$d]
        # D-6: subtract exclude hits (penalty x2 to clearly demote).
        $excludeCount = 0
        if ($DomainExcludes.ContainsKey($d)) {
            $excludeCount = Count-KwHits $haystack $DomainExcludes[$d]
        }
        $netCount = $count - ($excludeCount * 2)
        if ($netCount -gt 0) {
            $hits[$d] = $netCount
            if ($excludeCount -gt 0) {
                $detailParts += "${d}=${netCount}(raw=${count},exc=${excludeCount})"
            } else {
                $detailParts += "${d}=${netCount}"
            }
        }
    }
    if ($hits.Count -eq 0) {
        return [PSCustomObject]@{
            Domains=@(); Method='unknown'; Reason='no keyword hit (or all excluded)'; Confidence=0.0; HitDetail=""
        }
    }
    $sorted = @($hits.GetEnumerator() | Sort-Object Value -Descending)
    $top = $sorted[0]
    if ($sorted.Count -eq 1) {
        return [PSCustomObject]@{
            Domains=@($top.Key); Method='kw'; Reason="kw hits: $($top.Key)=$($top.Value)"; Confidence=0.85; HitDetail=($detailParts -join ', ')
        }
    }
    $second = $sorted[1]
    if ($top.Value -ge $second.Value * 2) {
        return [PSCustomObject]@{
            Domains=@($top.Key); Method='kw'; Reason="kw dominant: $($top.Key)=$($top.Value) > others"; Confidence=0.8; HitDetail=($detailParts -join ', ')
        }
    }
    $candidates = @($sorted | Select-Object -First 3 | ForEach-Object { $_.Key })
    $detail = ($sorted | Select-Object -First 3 | ForEach-Object { "$($_.Key)=$($_.Value)" }) -join ', '
    return [PSCustomObject]@{
        Domains=$candidates; Method='kw-ambiguous'; Reason="kw tied: $detail"; Confidence=0.5; HitDetail=($detailParts -join ', ')
    }
}

# --- Claude CLI fallback ---
function Get-DomainByClaude($note) {
    $tagStr = if ($note.Tags) { ($note.Tags -join ', ') } else { '(none)' }
    $sysPrompt = @"
You are an expert that classifies knowledge notes into domains. Classify the given note into one of the four domains:
- ai: AI, LLM, ChatGPT, Claude, machine learning, prompt, RAG, agent
- career-development: career, job change, skill-up, interview, market value, growth
- core-skills: documentation, presentation, learning method, thinking method, problem solving, framework
- project-management: project, agile, scrum, waterfall, program management, PMP
If the note is about Japanese corporate setup, tax, kyosai (small-business mutual aid), invoice (consumption tax), incorporation, etc., DO NOT classify as ai - return an empty array (none of the four domains fit).
If the note spans multiple domains, return multiple candidates.
"@
    $userPrompt = @"
Note title: $($note.Title)
Note tags: $tagStr

Return domain candidates as a JSON array (no code fence):
[{"domain":"<name>","confidence":<0.0-1.0>,"reason":"<one line>"}, ...]
If none of the four domains fit, return: []
"@
    $resp = Invoke-ClaudeCli -SystemPrompt $sysPrompt -Prompt $userPrompt -ExternalContent $note.Excerpt -TimeoutSec 90 -NoThrow
    if (-not $resp) {
        return [PSCustomObject]@{ Domains=@(); Method='claude-failed'; Reason='Claude CLI returned null'; Confidence=0.0 }
    }
    $json = $resp
    if ($resp -match '(?s)\[.*\]') { $json = $matches[0] }
    $parsed = $null
    try { $parsed = $json | ConvertFrom-Json } catch {
        return [PSCustomObject]@{ Domains=@(); Method='claude-parse-failed'; Reason="parse err: $($_.Exception.Message)"; Confidence=0.0 }
    }
    if (-not $parsed) {
        return [PSCustomObject]@{ Domains=@(); Method='claude-empty'; Reason='empty array'; Confidence=0.0 }
    }
    $domains = @()
    $reasons = @()
    $maxConf = 0.0
    foreach ($it in $parsed) {
        if (($it.PSObject.Properties.Name -contains 'domain') -and $DomainKeywords.ContainsKey($it.domain)) {
            $domains += $it.domain
            $c = 0.0
            if ($it.PSObject.Properties.Name -contains 'confidence') { $c = [double]$it.confidence }
            if ($c -gt $maxConf) { $maxConf = $c }
            $r = ''
            if ($it.PSObject.Properties.Name -contains 'reason') { $r = $it.reason }
            $reasons += "$($it.domain)($c): $r"
        }
    }
    return [PSCustomObject]@{
        Domains=$domains; Method='claude'; Reason=($reasons -join ' | '); Confidence=$maxConf
    }
}

# --- Chapter assignment ---
function Get-Chapter($note, $chapters) {
    if (-not $chapters -or $chapters.Count -eq 0) { return $null }
    $haystack = $note.FullText
    $best = $null
    $bestHits = 0
    foreach ($ch in $chapters) {
        $hits = Count-KwHits $haystack $ch.Keywords
        if ($hits -gt $bestHits) { $bestHits = $hits; $best = $ch }
    }
    if (-not $best) { return $chapters[0] }   # fallback: chapter 01
    return $best
}

# --- Per-domain proposal generation (refactored from the original main body) ---
function Write-DomainProposals {
    param(
        [string]$TargetDomain,
        $AllAssignments,
        $AllNotes,
        $Counts
    )

    $chapters = @(Get-ChaptersForDomain $TargetDomain)
    if ($chapters.Count -eq 0) {
        Write-Warning "No chapters defined for domain '$TargetDomain' in $KW_FILE - skipping"
        return
    }

    $targetAssignments = @($AllAssignments | Where-Object { $_.Domains -contains $TargetDomain })
    Write-Host ""
    Write-Host "[$TargetDomain] atomic notes assigned: $($targetAssignments.Count)"

    # Group by chapter
    $grouped = [ordered]@{}
    foreach ($ch in $chapters) { $grouped[$ch.Key] = @() }
    foreach ($a in $targetAssignments) {
        if ($a.Chapter -and $grouped.Contains($a.Chapter)) {
            $grouped[$a.Chapter] += $a
        }
    }

    # Unsorted-atomic for THIS domain MOC = notes where confidence < 0.5
    # (low-confidence and not-yet-categorized notes should be visible per-domain too)
    # NOTE: we list low-conf / unknown notes only in the _MOC.md.suggested footer
    # (not duplicated to chapter files).

    if ($DryRun) {
        Write-Host "  --- DryRun: would propose ---"
        foreach ($ch in $chapters) {
            $key = $ch.Key
            $items = @($grouped[$key])
            Write-Host "  [$key] ($($items.Count))"
            foreach ($a in $items) {
                $domCount = @($a.Domains).Count
                $multi = if ($domCount -gt 1) { " <multi:$($a.Domains -join ',')>" } else { "" }
                Write-Host "    - $($a.Title)$multi  [conf=$([math]::Round($a.Confidence,2)) method=$($a.Method)]"
            }
        }
        $unassigned = @($targetAssignments | Where-Object { -not $_.Chapter })
        if ($unassigned.Count -gt 0) {
            Write-Host "  [unassigned chapter] ($($unassigned.Count))"
            foreach ($a in $unassigned) { Write-Host "    - $($a.Title)" }
        }
        return
    }

    # --- Prepare proposals dir ---
    $proposalsDir = Join-Path (Join-Path $WIKI_SYS $TargetDomain) ".proposals"
    if (-not (Test-Path $proposalsDir)) {
        New-Item -ItemType Directory -Path $proposalsDir -Force | Out-Null
    }

    # --- Inherit existing _MOC.md frontmatter (title / created) if present ---
    $existingMoc = Join-Path (Join-Path $WIKI_SYS $TargetDomain) "_MOC.md"
    $existingFmTitle   = "$TargetDomain - Map of Content"
    $existingFmCreated = (Get-Date -Format "yyyy-MM-dd")
    if (Test-Path $existingMoc) {
        $mocRaw = [System.IO.File]::ReadAllText($existingMoc, [System.Text.Encoding]::UTF8)
        if ($mocRaw -match '(?s)^\s*---\r?\n(.*?)\r?\n---') {
            $mocFm = $matches[1]
            if ($mocFm -match '(?m)^title:\s*(.+?)\s*$')   { $existingFmTitle   = $matches[1].Trim() }
            if ($mocFm -match '(?m)^created:\s*(.+?)\s*$') { $existingFmCreated = $matches[1].Trim() }
        }
    }

    $today = Get-Date -Format "yyyy-MM-dd"
    $now   = Get-Date -Format "HH:mm"

    # --- Generate _MOC.md.suggested ---
    $sb = New-Object System.Text.StringBuilder
    [void]$sb.AppendLine("---")
    [void]$sb.AppendLine("title: $existingFmTitle")
    [void]$sb.AppendLine("domain: $TargetDomain")
    [void]$sb.AppendLine("created: $existingFmCreated")
    [void]$sb.AppendLine("updated: $today")
    [void]$sb.AppendLine("tags: [domain, moc]")
    [void]$sb.AppendLine("generator: atomic-to-systemic-batch (D-6)")
    [void]$sb.AppendLine("---")
    [void]$sb.AppendLine("")
    [void]$sb.AppendLine("# $existingFmTitle (suggested)")
    [void]$sb.AppendLine("")
    [void]$sb.AppendLine("> This file is an auto-generated **proposal** by ``atomic-to-systemic-batch.ps1``.")
    [void]$sb.AppendLine("> The original ``_MOC.md`` is untouched. Review and merge needed parts manually.")
    [void]$sb.AppendLine("")
    [void]$sb.AppendLine("---")
    [void]$sb.AppendLine("")
    [void]$sb.AppendLine("## Chapters")
    [void]$sb.AppendLine("")
    [void]$sb.AppendLine("| # | File | Theme |")
    [void]$sb.AppendLine("|---|------|-------|")
    foreach ($ch in $chapters) {
        [void]$sb.AppendLine("| $($ch.Num) | [[$($ch.Key)]] | (chapter theme) |")
    }
    [void]$sb.AppendLine("")
    [void]$sb.AppendLine("---")
    [void]$sb.AppendLine("")
    [void]$sb.AppendLine("## Related Atomic Notes (auto-proposed $today)")
    [void]$sb.AppendLine("")

    foreach ($ch in $chapters) {
        $key = $ch.Key
        $items = @($grouped[$key])
        if ($items.Count -eq 0) { continue }
        [void]$sb.AppendLine("### $key")
        [void]$sb.AppendLine("")
        foreach ($a in $items) {
            $extra = ""
            $domCount = @($a.Domains).Count
            if ($domCount -gt 1) {
                $others = ($a.Domains | Where-Object { $_ -ne $TargetDomain }) -join ', '
                $extra += " *(also: $others)*"
            }
            if ($a.Confidence -lt 0.6) { $extra += " *(low-conf)*" }
            [void]$sb.AppendLine("- [[$($a.Stem)]] - $($a.Title)$extra")
        }
        [void]$sb.AppendLine("")
    }

    $unassignedChapter = @($targetAssignments | Where-Object { -not $_.Chapter })
    if ($unassignedChapter.Count -gt 0) {
        [void]$sb.AppendLine("### (unassigned chapter)")
        [void]$sb.AppendLine("")
        foreach ($a in $unassignedChapter) { [void]$sb.AppendLine("- [[$($a.Stem)]] - $($a.Title)") }
        [void]$sb.AppendLine("")
    }

    # D-6: append _unsorted_atomic section listing notes with no domain or confidence < 0.5.
    # This is the same global list across all domains (informational).
    $unsorted = @($AllAssignments | Where-Object {
        (@($_.Domains).Count -eq 0) -or ($_.Confidence -lt 0.5)
    })
    if ($unsorted.Count -gt 0) {
        [void]$sb.AppendLine("---")
        [void]$sb.AppendLine("")
        [void]$sb.AppendLine("## _unsorted_atomic (confidence < 0.5 or no domain hit)")
        [void]$sb.AppendLine("")
        [void]$sb.AppendLine("> These atomic notes could not be confidently assigned to any of the 4 domains.")
        [void]$sb.AppendLine("> Candidates for new domains; see ``evolution/patterns/`` files generated by atomic-to-systemic-batch -Domain all.")
        [void]$sb.AppendLine("")
        foreach ($a in $unsorted) {
            $domStr = if (@($a.Domains).Count -gt 0) { $a.Domains -join ',' } else { '(none)' }
            [void]$sb.AppendLine("- [[$($a.Stem)]] - $($a.Title)  *(domains: $domStr, conf: $([math]::Round($a.Confidence,2)))*")
        }
        [void]$sb.AppendLine("")
    }

    [void]$sb.AppendLine("---")
    [void]$sb.AppendLine("")
    [void]$sb.AppendLine("## Generation Info")
    [void]$sb.AppendLine("")
    [void]$sb.AppendLine("- Generated: $today $now")
    [void]$sb.AppendLine("- Atomic total: $($AllNotes.Count)")
    [void]$sb.AppendLine("- Assigned to '$TargetDomain': $($targetAssignments.Count)")
    [void]$sb.AppendLine("- Decision methods: fm=$($Counts.fm), kw=$($Counts.kw), claude=$($Counts.claude), unknown=$($Counts.unknown)")
    [void]$sb.AppendLine("- Detailed reasons: see ``_assignment.json``")

    $mocPath = Join-Path $proposalsDir "_MOC.md.suggested"
    Write-NoBOM $mocPath $sb.ToString()
    Write-Host "  wrote: $mocPath"

    # --- Per-chapter stub file generation removed in v6.0 spec (案 A) ---
    # 旧仕様では各章ごとに {NN}_{name}.md.suggested (章スタブ) を生成していたが、
    # v6.0 案 A では synthesize バッチが wiki/systemic/{domain}/{NN}_{name}.md に
    # 章本文を直接配置するため、章スタブは不要になった。
    # -OnlyMOC スイッチは互換性のため受け付けるが、現状は no-op (常にスタブ生成なし)。

    # --- _assignment.json ---
    $jsonObj = [PSCustomObject]@{
        generated_at = "$today $now"
        domain       = $TargetDomain
        atomic_total = $AllNotes.Count
        target_count = $targetAssignments.Count
        summary      = [PSCustomObject]@{
            fm      = $Counts.fm
            kw      = $Counts.kw
            claude  = $Counts.claude
            unknown = $Counts.unknown
        }
        assignments  = ($AllAssignments | ForEach-Object {
            [PSCustomObject]@{
                stem       = $_.Stem
                title      = $_.Title
                sub        = $_.Sub
                domains    = $_.Domains
                chapter    = $_.Chapter
                method     = $_.Method
                confidence = [math]::Round($_.Confidence, 2)
                reason     = $_.Reason
                tags       = $_.Tags
            }
        })
    }
    $jsonPath = Join-Path $proposalsDir "_assignment.json"
    $jsonStr  = $jsonObj | ConvertTo-Json -Depth 6
    Write-NoBOM $jsonPath $jsonStr
    Write-Host "  wrote: $jsonPath"
}

# --- evolution/patterns: new-domain candidate file (D-6, F-C1g pre-input) ---
function Write-NewDomainCandidate {
    param(
        $AllAssignments,
        $AllNotes
    )

    $unsorted = @($AllAssignments | Where-Object {
        (@($_.Domains).Count -eq 0) -or ($_.Confidence -lt 0.5)
    })
    if ($unsorted.Count -eq 0) {
        Write-Host "  (no unsorted atomic notes; skipping evolution/patterns)"
        return
    }

    if (-not (Test-Path $EVO_PATTERNS)) {
        New-Item -ItemType Directory -Path $EVO_PATTERNS -Force | Out-Null
    }

    $today = Get-Date -Format "yyyy-MM-dd"
    $month = Get-Date -Format "yyyy-MM"
    $now   = Get-Date -Format "HH:mm"

    # Collect tag co-occurrence to hint at potential new domains.
    $tagFreq = @{}
    foreach ($a in $unsorted) {
        if (-not $a.Tags) { continue }
        foreach ($t in $a.Tags) {
            if ([string]::IsNullOrWhiteSpace($t)) { continue }
            $tk = $t.Trim()
            if (-not $tagFreq.ContainsKey($tk)) { $tagFreq[$tk] = 0 }
            $tagFreq[$tk]++
        }
    }
    $topTags = @($tagFreq.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 10)

    $titleSuffix = M 'newdomain/title_suffix'
    $heading     = M 'newdomain/heading'
    $intro       = M 'newdomain/intro'
    $usage       = M 'newdomain/usage'
    $genAt       = M 'newdomain/gen_at'
    $totalLbl    = M 'newdomain/total'
    $unsortedLbl = M 'newdomain/unsorted'
    $countUnit   = M 'newdomain/unsorted_count_unit'
    $listHd      = M 'newdomain/list_heading'
    $tagHd       = M 'newdomain/tag_heading'
    $tagCol      = M 'newdomain/tag_col'
    $countCol    = M 'newdomain/count_col'
    $seedHd      = M 'newdomain/seed_heading'
    $seedBiz     = M 'newdomain/seed_business'
    $seedNone    = M 'newdomain/seed_none'

    $sb = New-Object System.Text.StringBuilder
    [void]$sb.AppendLine("---")
    [void]$sb.AppendLine("title: $month $titleSuffix")
    [void]$sb.AppendLine("type: pattern")
    [void]$sb.AppendLine("created: $today")
    [void]$sb.AppendLine("updated: $today")
    [void]$sb.AppendLine("tags: [evolution, pattern, new-domain-candidate, atomic-to-systemic]")
    [void]$sb.AppendLine("generator: atomic-to-systemic-batch (D-6)")
    [void]$sb.AppendLine("---")
    [void]$sb.AppendLine("")
    [void]$sb.AppendLine("# $month $heading")
    [void]$sb.AppendLine("")
    [void]$sb.AppendLine($intro)
    [void]$sb.AppendLine("")
    [void]$sb.AppendLine($usage)
    [void]$sb.AppendLine("")
    [void]$sb.AppendLine("- ${genAt}: $today $now")
    [void]$sb.AppendLine("- ${totalLbl}: $($AllNotes.Count)")
    [void]$sb.AppendLine("- ${unsortedLbl}: $($unsorted.Count) ${countUnit}")
    [void]$sb.AppendLine("")
    [void]$sb.AppendLine("---")
    [void]$sb.AppendLine("")
    [void]$sb.AppendLine("## $listHd")
    [void]$sb.AppendLine("")
    foreach ($a in $unsorted) {
        $domStr = if (@($a.Domains).Count -gt 0) { $a.Domains -join ',' } else { '(none)' }
        $tagStr = if ($a.Tags) { ($a.Tags -join ', ') } else { '(none)' }
        [void]$sb.AppendLine("### [[$($a.Stem)]]")
        [void]$sb.AppendLine("- title: $($a.Title)")
        [void]$sb.AppendLine("- sub: $($a.Sub)")
        [void]$sb.AppendLine("- domains: $domStr")
        [void]$sb.AppendLine("- confidence: $([math]::Round($a.Confidence,2))")
        [void]$sb.AppendLine("- method: $($a.Method)")
        [void]$sb.AppendLine("- reason: $($a.Reason)")
        [void]$sb.AppendLine("- tags: $tagStr")
        [void]$sb.AppendLine("")
    }

    if ($topTags.Count -gt 0) {
        [void]$sb.AppendLine("---")
        [void]$sb.AppendLine("")
        [void]$sb.AppendLine("## $tagHd")
        [void]$sb.AppendLine("")
        [void]$sb.AppendLine("| $tagCol | $countCol |")
        [void]$sb.AppendLine("|---|---|")
        foreach ($t in $topTags) {
            [void]$sb.AppendLine("| $($t.Key) | $($t.Value) |")
        }
        [void]$sb.AppendLine("")
    }

    # Domain seed proposals (heuristic): if top tags include certain known patterns, suggest a domain.
    [void]$sb.AppendLine("---")
    [void]$sb.AppendLine("")
    [void]$sb.AppendLine("## $seedHd")
    [void]$sb.AppendLine("")
    $tagJoined = ($topTags | ForEach-Object { $_.Key }) -join ' '
    $seeds = @()
    if ($tagJoined -match 'tax|kyosai|invoice|company-formation|incorporation') {
        $seeds += "- $seedBiz"
    }
    if ($seeds.Count -eq 0) {
        $seeds += "- $seedNone"
    }
    foreach ($s in $seeds) { [void]$sb.AppendLine($s) }
    [void]$sb.AppendLine("")

    # Filename: month + msg lookup. Build via concatenation to keep script body ASCII.
    $filename = "${month}_" + $heading + ".md"
    $outPath = Join-Path $EVO_PATTERNS $filename
    Write-NoBOM $outPath $sb.ToString()
    Write-Host "  wrote: $outPath"
}

# --- Main ---
Write-Host "=== atomic-to-systemic-batch (D-6) ==="
Write-Host "Domain: $Domain  DryRun: $DryRun  OnlyMOC: $OnlyMOC  NoClaude: $NoClaude"
Write-Host ""

# Resolve target domains
$targetDomains = @()
if ($Domain -eq 'all') {
    $targetDomains = @('ai','career-development','core-skills','project-management')
} else {
    $targetDomains = @($Domain)
}

$notes = @(Get-AtomicNotes)
Write-Host "atomic notes loaded: $($notes.Count)"
Write-Host ""

# --- Classify each note ONCE (the assignment is global, not per-target-domain) ---
$assignments = @()
$kwCount=0; $claudeCount=0; $unknownCount=0; $fmCount=0

foreach ($n in $notes) {
    $kwResult = Get-DomainByKW $n
    $finalDomains = @($kwResult.Domains)
    $finalMethod  = $kwResult.Method
    $finalReason  = $kwResult.Reason
    $finalConf    = $kwResult.Confidence

    $needsClaude = ($kwResult.Method -eq 'kw-ambiguous') -or ($kwResult.Method -eq 'unknown')
    if ($needsClaude -and (-not $NoClaude)) {
        Write-Host "  [Claude] $($n.Stem)  -- $($kwResult.Reason)"
        $cl = Get-DomainByClaude $n
        if (@($cl.Domains).Count -gt 0) {
            $finalDomains = @($cl.Domains)
            $finalMethod  = $cl.Method
            $finalReason  = "$($kwResult.Reason) -> $($cl.Reason)"
            $finalConf    = $cl.Confidence
            $claudeCount++
        } else {
            $finalReason = "$($kwResult.Reason) -> claude failed/empty: $($cl.Reason)"
            # If Claude returned empty (note doesn't fit any domain), keep Domains empty -> falls into _unsorted_atomic.
            $finalDomains = @()
            $finalMethod = 'claude-empty'
            $finalConf = 0.0
        }
    } elseif ($kwResult.Method -eq 'fm') {
        $fmCount++
    } elseif ($kwResult.Method -eq 'kw') {
        $kwCount++
    } elseif ($kwResult.Method -eq 'unknown') {
        $unknownCount++
    }

    # Chapter assignment per (multi-)domain: pick the chapter that scores highest in
    # the FIRST assigned domain (to avoid generating multiple chapter assignments
    # in a single _assignment.json - the Chapter field stays domain-agnostic for
    # back-compat with the PoC schema. Per-domain proposal generation re-evaluates
    # chapter via Get-Chapter using that domain's chapters.)
    #
    # 自動採用方針 (案 A、spec §4.2.3): 信頼度 >= $AUTO_ADOPT_THRESHOLD (0.8) のみ章割当を確定。
    # 閾値未満は Chapter=null (未割当) として _unsorted_atomic に集約され、
    # synthesize 段階の対象から外れる ("判断に困るものは作業しない" 方針)。
    $chapter = $null
    if (@($finalDomains).Count -gt 0 -and $finalConf -ge $AUTO_ADOPT_THRESHOLD) {
        $primaryDom = $finalDomains[0]
        $chs = @(Get-ChaptersForDomain $primaryDom)
        $chapter = Get-Chapter $n $chs
    }

    $assignments += [PSCustomObject]@{
        Path       = $n.Path
        Sub        = $n.Sub
        Stem       = $n.Stem
        Title      = $n.Title
        Tags       = $n.Tags
        Domains    = $finalDomains
        Chapter    = if ($chapter) { $chapter.Key } else { $null }
        Method     = $finalMethod
        Confidence = $finalConf
        Reason     = $finalReason
    }
}

Write-Host ""
Write-Host "decision summary: fm=$fmCount  kw=$kwCount  claude=$claudeCount  unknown=$unknownCount"

$counts = [PSCustomObject]@{ fm=$fmCount; kw=$kwCount; claude=$claudeCount; unknown=$unknownCount }

# --- Generate proposals per target domain ---
foreach ($td in $targetDomains) {
    # Re-evaluate chapter assignment per domain for accurate per-domain chapter grouping.
    # The original $assignments[].Chapter is for the PRIMARY domain only; we rebuild a
    # per-domain assignment list with the chapter computed against $td's chapters.
    $chsForTd = @(Get-ChaptersForDomain $td)
    $perDomainAssignments = foreach ($a in $assignments) {
        if ($a.Domains -contains $td) {
            # Re-find original note for chapter recomputation
            $origNote = $notes | Where-Object { $_.Path -eq $a.Path } | Select-Object -First 1
            $ch = $null
            if ($origNote) {
                $ch = Get-Chapter $origNote $chsForTd
            }
            [PSCustomObject]@{
                Path = $a.Path; Sub = $a.Sub; Stem = $a.Stem; Title = $a.Title; Tags = $a.Tags
                Domains = $a.Domains
                Chapter = if ($ch) { $ch.Key } else { $null }
                Method = $a.Method; Confidence = $a.Confidence; Reason = $a.Reason
            }
        } else {
            $a
        }
    }
    Write-DomainProposals -TargetDomain $td -AllAssignments $perDomainAssignments -AllNotes $notes -Counts $counts
}

# --- New-domain candidate file (when running -Domain all and not DryRun) ---
if ($Domain -eq 'all' -and (-not $DryRun)) {
    Write-Host ""
    Write-Host "Writing evolution/patterns/ new-domain candidate file..."
    Write-NewDomainCandidate -AllAssignments $assignments -AllNotes $notes
}

# --- log.md append (skip in DryRun) ---
if (-not $DryRun) {
    $today = Get-Date -Format "yyyy-MM-dd"
    $now   = Get-Date -Format "HH:mm"
    $domStr = $targetDomains -join ','
    $assignedTotal = ($targetDomains | ForEach-Object {
        $td = $_
        @($assignments | Where-Object { $_.Domains -contains $td }).Count
    }) -join '/'
    $logLine = "$today $now | atomic-to-systemic | proposed: domains=$domStr counts=$assignedTotal`n"
    Append-NoBOM $LOG_FILE $logLine
}

Write-Host ""
Write-Host "=== done ==="
exit 0
