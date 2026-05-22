<#
.SYNOPSIS
    Auto-build frontmatter related: links across wiki/atomic/ notes via Claude CLI.
.DESCRIPTION
    Plan-C implementation. For each target note: extract top 8 candidates by
    pre-filter (title similarity + tag overlap + body BoW Jaccard), then call
    Claude CLI for batch relatedness scoring.

    Confidence tiers (aligned with .claude/rules/wikilink.md sec5 and classify.md):
      score >= 0.8 -> add to frontmatter `related:`
      0.5 <= score < 0.8 -> add to frontmatter `related_pending:`
      score < 0.5 -> reject

    Existing `related:` / `related_pending:` are union-merged (manual edits preserved).
    Bidirectional: pass 1 collects all decisions, pass 2 fills missing reverse refs.

    Coexists with ingest-batch.ps1 `Apply-WikiLinks` by separation of concerns:
      - ingest side: inline `[[...]]` in body
      - this batch: frontmatter `related:` construction

    Japanese strings (Claude prompts, user-facing messages) are externalized to
    wikilink-prompts.txt under _product/modules/wikilink/prompts/ (B-method:
    ASCII script + external txt). See _planning/specs/02-architecture.md "PowerShell script
    i18n method" section.

.PARAMETER WhatIf
    Dry-run: print decisions, no file writes.

.PARAMETER LimitFiles
    Process first N files only. 0 = no limit. Without -WhatIf and LimitFiles=0,
    a confirmation prompt is shown.

.PARAMETER Incremental
    Skip notes whose frontmatter `claudian_last_run` is newer than file mtime.

.NOTES
    Author: Vault Archivist Project
    Created: 2026-05-01
    Updated: 2026-05-03 (Q3 B-method conversion: ASCII script + external prompts)
    Run policy: RemoteSigned (no -ExecutionPolicy Bypass needed)
    Depends on: Invoke-ClaudeCli.ps1 (in _product/scripts/), claude CLI in PATH,
                wikilink-prompts.txt (_product/modules/wikilink/prompts/, UTF-8 no BOM)
#>

[CmdletBinding(SupportsShouldProcess=$true)]
param(
    [int]$LimitFiles = 0,
    [switch]$Incremental
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

# ---- Paths ----
$VAULT       = Join-Path $env:USERPROFILE "Obsidian-Top"
$SHARED      = Join-Path $VAULT "_product\scripts"
$WIKI_ATOMIC = Join-Path $VAULT "wiki\atomic"
$LOG_FILE    = Join-Path $VAULT "log.md"
$PROMPTS_FILE = Join-Path $VAULT "_product\modules\wikilink\prompts\wikilink-prompts.txt"

$ATOMIC_DIRS = @(
    (Join-Path $WIKI_ATOMIC "analysis"),
    (Join-Path $WIKI_ATOMIC "decisions"),
    (Join-Path $WIKI_ATOMIC "insights")
)

# ---- Load common helper ----
. (Join-Path $SHARED "Invoke-ClaudeCli.ps1")

function Write-NoBOM([string]$Path, [string]$Content) {
    [System.IO.File]::WriteAllText($Path, $Content, [System.Text.UTF8Encoding]::new($false))
}
function Append-NoBOM([string]$Path, [string]$Content) {
    [System.IO.File]::AppendAllText($Path, $Content, [System.Text.UTF8Encoding]::new($false))
}

# ---- External prompts loader (B-method) ----
# Format: lines starting with @@<key> begin a section; subsequent lines until
# next @@<key> or EOF are the value. Lines starting with # are comments.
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
        } elseif ($currentKey -ne $null -and -not ($line -match '^#')) {
            [void]$sb.AppendLine($line)
        }
    }
    if ($currentKey) { $result[$currentKey] = $sb.ToString().TrimEnd("`r","`n") }
    return $result
}

$PROMPTS = Load-Prompts $PROMPTS_FILE

# ---- Safety prompt for full-apply mode ----
$isDryRun = $WhatIfPreference
if ((-not $isDryRun) -and $LimitFiles -eq 0) {
    Write-Warning $PROMPTS['msg_full_apply_warning']
    $ans = Read-Host $PROMPTS['confirm_prompt']
    if ($ans -ne "yes") {
        Write-Host $PROMPTS['msg_aborted']
        exit 0
    }
}

# ---- Frontmatter parser ----
function Parse-Frontmatter([string]$Text) {
    # Returns: PSCustomObject @{ Front = [hashtable]; Body = string; HasFront = bool; RawFront = string }
    $result = [pscustomobject]@{
        Front    = @{}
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

    # Minimal YAML parser: supports `key: value`, `key: [inline,list]`, `key:\n  - item`
    $front = [ordered]@{}
    $lines = $rawYaml -split "\r?\n"
    $currentKey = $null
    $currentList = $null
    foreach ($line in $lines) {
        if ($line -match '^([A-Za-z_][A-Za-z0-9_]*):\s*$') {
            # block list start
            if ($currentKey -and $null -ne $currentList) { $front[$currentKey] = $currentList }
            $currentKey  = $matches[1]
            $currentList = New-Object System.Collections.ArrayList
        } elseif ($line -match '^\s+-\s*(.+?)\s*$' -and $currentKey -and $null -ne $currentList) {
            $val = $matches[1]
            # Strip surrounding quotes from `"[[...]]"`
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
            # inline list [a, b, c]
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

# ---- Frontmatter serializer ----
function Serialize-Frontmatter([System.Collections.IDictionary]$Front) {
    $sb = New-Object System.Text.StringBuilder
    [void]$sb.AppendLine("---")
    foreach ($key in $Front.Keys) {
        $v = $Front[$key]
        if ($v -is [System.Collections.IList] -and $v -isnot [string]) {
            if ($v.Count -eq 0) {
                # empty array -> inline []
                [void]$sb.AppendLine("${key}: []")
            } elseif ($key -in @('tags')) {
                # tags as inline list (existing convention)
                $items = ($v | ForEach-Object { $_ }) -join ', '
                [void]$sb.AppendLine("${key}: [$items]")
            } else {
                # everything else as block list (related, related_pending, etc.)
                [void]$sb.AppendLine("${key}:")
                foreach ($item in $v) {
                    if ($item -match '^\[\[.+\]\]$') {
                        [void]$sb.AppendLine("  - `"$item`"")
                    } else {
                        [void]$sb.AppendLine("  - $item")
                    }
                }
            }
        } else {
            [void]$sb.AppendLine("${key}: $v")
        }
    }
    [void]$sb.AppendLine("---")
    return $sb.ToString()
}

# ---- Note metadata extraction ----
function Get-NoteTitle([System.IO.FileInfo]$File, [System.Collections.IDictionary]$Front) {
    if ($Front.Contains('title') -and $Front['title']) { return [string]$Front['title'] }
    # Strip date prefix from filename
    $stem = [IO.Path]::GetFileNameWithoutExtension($File.Name)
    return ($stem -replace '^\d{4}-\d{2}-\d{2}_', '')
}

function Get-NoteStem([System.IO.FileInfo]$File) {
    # WikiLink stem (filename without extension)
    return [IO.Path]::GetFileNameWithoutExtension($File.Name)
}

# ---- BoW (Bag of Words) Jaccard similarity ----
function Get-BowTokens([string]$Text) {
    if ([string]::IsNullOrEmpty($Text)) { return @() }
    # Extract alphanumeric tokens (3+ chars) and CJK runs (2+ chars).
    # Minimal mixed-language tokenizer.
    $tokens = New-Object System.Collections.Generic.HashSet[string]
    foreach ($m in [regex]::Matches($Text.ToLower(), '[a-z0-9]{3,}')) {
        [void]$tokens.Add($m.Value)
    }
    foreach ($m in [regex]::Matches($Text, '[\p{IsCJKUnifiedIdeographs}\p{IsHiragana}\p{IsKatakana}]{2,}')) {
        [void]$tokens.Add($m.Value)
    }
    return $tokens
}

function Get-Jaccard([System.Collections.Generic.HashSet[string]]$A, [System.Collections.Generic.HashSet[string]]$B) {
    if ($A.Count -eq 0 -and $B.Count -eq 0) { return 0.0 }
    $intersect = 0
    foreach ($t in $A) { if ($B.Contains($t)) { $intersect++ } }
    $union = $A.Count + $B.Count - $intersect
    if ($union -eq 0) { return 0.0 }
    return [double]$intersect / [double]$union
}

# ---- Title similarity (substring + simple n-gram) ----
function Get-TitleSimilarity([string]$T1, [string]$T2) {
    if ([string]::IsNullOrEmpty($T1) -or [string]::IsNullOrEmpty($T2)) { return 0.0 }
    $a = $T1.ToLower(); $b = $T2.ToLower()
    if ($a -eq $b) { return 1.0 }
    if ($a.Contains($b) -or $b.Contains($a)) { return 0.7 }
    # Common 2-gram ratio
    $gA = New-Object System.Collections.Generic.HashSet[string]
    for ($i = 0; $i -lt $a.Length - 1; $i++) { [void]$gA.Add($a.Substring($i, 2)) }
    $gB = New-Object System.Collections.Generic.HashSet[string]
    for ($i = 0; $i -lt $b.Length - 1; $i++) { [void]$gB.Add($b.Substring($i, 2)) }
    return Get-Jaccard $gA $gB
}

# ---- Tag overlap count ----
function Get-TagOverlap($TagsA, $TagsB) {
    if (-not $TagsA -or -not $TagsB) { return 0 }
    if ($TagsA -isnot [System.Collections.IList]) { return 0 }
    if ($TagsB -isnot [System.Collections.IList]) { return 0 }
    $setA = New-Object System.Collections.Generic.HashSet[string]
    foreach ($t in $TagsA) { [void]$setA.Add($t.ToString().ToLower()) }
    $count = 0
    foreach ($t in $TagsB) { if ($setA.Contains($t.ToString().ToLower())) { $count++ } }
    return $count
}

# ---- Candidate extraction (top 8) ----
function Get-LinkCandidates($Target, $AllNotes, [int]$TopK = 8) {
    $scored = @()
    foreach ($cand in $AllNotes) {
        if ($cand.Path -eq $Target.Path) { continue }
        $titleSim = Get-TitleSimilarity $Target.Title $cand.Title
        $tagOver  = Get-TagOverlap $Target.Tags $cand.Tags
        $bowJac   = Get-Jaccard $Target.Tokens $cand.Tokens
        # Weighted sum (title similarity weighted higher; tag overlap is strong signal)
        $score    = ($titleSim * 0.4) + ([math]::Min($tagOver, 5) / 5.0 * 0.3) + ($bowJac * 0.3)
        $scored  += [pscustomobject]@{
            Note     = $cand
            PreScore = $score
        }
    }
    $top = $scored | Sort-Object -Property PreScore -Descending | Select-Object -First $TopK
    # Cut off near-zero PreScore (do not waste Claude calls on unrelated)
    return @($top | Where-Object { $_.PreScore -gt 0.05 })
}

# ---- Load all notes ----
function Load-AllNotes() {
    $notes = New-Object System.Collections.ArrayList
    foreach ($dir in $ATOMIC_DIRS) {
        if (-not (Test-Path -LiteralPath $dir)) { continue }
        $files = Get-ChildItem -LiteralPath $dir -Filter "*.md" -File -ErrorAction SilentlyContinue
        foreach ($f in $files) {
            $raw = [System.IO.File]::ReadAllText($f.FullName, [System.Text.Encoding]::UTF8)
            $parsed = Parse-Frontmatter $raw
            $title = Get-NoteTitle $f $parsed.Front
            $tags  = if ($parsed.Front.Contains('tags')) { $parsed.Front['tags'] } else { @() }
            $bodyForToken = if ($parsed.Body.Length -gt 4000) { $parsed.Body.Substring(0, 4000) } else { $parsed.Body }
            $tokens = Get-BowTokens "$title $bodyForToken"
            $note = [pscustomobject]@{
                Path      = $f.FullName
                File      = $f
                Stem      = Get-NoteStem $f
                Title     = $title
                Tags      = $tags
                Tokens    = $tokens
                Front     = $parsed.Front
                Body      = $parsed.Body
                RawFront  = $parsed.RawFront
                HasFront  = $parsed.HasFront
                Summary   = ($parsed.Body -replace '\s+', ' ').Trim()
            }
            if ($note.Summary.Length -gt 200) {
                $note.Summary = $note.Summary.Substring(0, 200)
            }
            [void]$notes.Add($note)
        }
    }
    return $notes
}

# ---- Claude scoring (uses external prompt with placeholder substitution) ----
function Invoke-RelatednessScoring($TargetNote, $Candidates) {
    if (-not $Candidates -or $Candidates.Count -eq 0) { return @() }

    $sysPrompt = $PROMPTS['system_prompt']

    $bodyHead = if ($TargetNote.Body.Length -gt 600) { $TargetNote.Body.Substring(0, 600) } else { $TargetNote.Body }

    $candText = New-Object System.Text.StringBuilder
    foreach ($c in $Candidates) {
        [void]$candText.AppendLine("---")
        [void]$candText.AppendLine("title: $($c.Note.Title)")
        [void]$candText.AppendLine("summary: $($c.Note.Summary)")
    }
    [void]$candText.AppendLine("---")

    $userPrompt = $PROMPTS['user_prompt'].Replace('{TARGET_TITLE}', $TargetNote.Title).Replace('{TARGET_BODY}', $bodyHead)

    try {
        $resp = Invoke-ClaudeCli -SystemPrompt $sysPrompt -Prompt $userPrompt -ExternalContent $candText.ToString() -TimeoutSec 120 -NoThrow
    } catch {
        Write-Warning "$($PROMPTS['msg_claude_call_failed']) $_"
        return @()
    }
    if ([string]::IsNullOrWhiteSpace($resp)) { return @() }

    # Extract JSON (tolerate code blocks and surrounding noise)
    $jsonText = $resp.Trim()
    $jsonMatch = [regex]::Match($jsonText, '\[\s*(?:\{.*?\}\s*,?\s*)*\]', 'Singleline')
    if ($jsonMatch.Success) { $jsonText = $jsonMatch.Value }

    try {
        $parsed = $jsonText | ConvertFrom-Json -ErrorAction Stop
    } catch {
        $head = $resp.Substring(0, [Math]::Min(120, $resp.Length))
        Write-Warning "$($PROMPTS['msg_claude_json_parse_failed']) $_ (response head: $head)"
        return @()
    }
    if (-not $parsed) { return @() }
    return @($parsed)
}

# ---- Main: load all notes ----
$allNotes = Load-AllNotes
Write-Host "Loaded $($allNotes.Count) notes from wiki/atomic/"

# Incremental filter
$targetNotes = $allNotes
if ($Incremental) {
    $targetNotes = @($allNotes | Where-Object {
        if (-not $_.Front.Contains('claudian_last_run')) { return $true }
        $lastRunStr = [string]$_.Front['claudian_last_run']
        try {
            $lastRun = [datetime]::Parse($lastRunStr)
            return $_.File.LastWriteTime -gt $lastRun
        } catch {
            return $true
        }
    })
    Write-Host "Incremental mode: $($targetNotes.Count) note(s) need processing"
}

if ($LimitFiles -gt 0) {
    $targetNotes = @($targetNotes | Select-Object -First $LimitFiles)
    Write-Host "LimitFiles applied: processing first $($targetNotes.Count) note(s)"
}

if (-not $targetNotes -or $targetNotes.Count -eq 0) {
    Write-Host "No notes to process. Exiting."
    exit 0
}

# ---- Pass 1: score every target via Claude ----
$nowIso = (Get-Date).ToString('yyyy-MM-ddTHH:mm')
$decisions = @{}    # key=path, value=@{ Related=@(); Pending=@() }

# For bidirectional reverse references
$reverseMap = @{}   # key=path-of-other, value=@(@{From=path; Score=...; Stem=...}, ...)

foreach ($t in $targetNotes) {
    Write-Host ""
    Write-Host "[Target] $($t.Stem)"
    $cands = @(Get-LinkCandidates -Target $t -AllNotes $allNotes -TopK 8)
    if ($cands.Count -eq 0) {
        Write-Host "  (no pre-filter candidates)"
        $decisions[$t.Path] = @{ Related = @(); Pending = @() }
        continue
    }
    Write-Host "  Pre-filter candidates: $($cands.Count)"
    foreach ($c in $cands) {
        Write-Host ("    - {0,-50} pre={1:N3}" -f $c.Note.Stem, $c.PreScore)
    }

    $scored = @(Invoke-RelatednessScoring -TargetNote $t -Candidates $cands)
    Write-Host "  Claude returned $($scored.Count) score(s)"

    $rel = New-Object System.Collections.ArrayList
    $pen = New-Object System.Collections.ArrayList
    foreach ($s in $scored) {
        $titleHit = $s.title
        $matchCand = $cands | Where-Object { $_.Note.Title -eq $titleHit } | Select-Object -First 1
        if (-not $matchCand) {
            # Fuzzy title match (substring)
            $matchCand = $cands | Where-Object { $titleHit -and ($_.Note.Title.Contains($titleHit) -or $titleHit.Contains($_.Note.Title)) } | Select-Object -First 1
        }
        if (-not $matchCand) { continue }
        $score = [double]$s.score
        $stem = $matchCand.Note.Stem
        $reason = if (@($s.PSObject.Properties.Match('reason')).Count -gt 0) { $s.reason } else { "" }
        Write-Host ("    -> {0,-50} score={1:N2} ({2})" -f $stem, $score, $reason)
        if ($score -ge 0.8) {
            [void]$rel.Add(@{ Stem = $stem; Path = $matchCand.Note.Path; Score = $score })
        } elseif ($score -ge 0.5) {
            [void]$pen.Add(@{ Stem = $stem; Path = $matchCand.Note.Path; Score = $score })
        }
    }
    $decisions[$t.Path] = @{ Related = $rel; Pending = $pen }

    # Reverse refs aggregation
    foreach ($r in $rel) {
        if (-not $reverseMap.ContainsKey($r.Path)) { $reverseMap[$r.Path] = New-Object System.Collections.ArrayList }
        [void]$reverseMap[$r.Path].Add(@{ Stem = $t.Stem; Path = $t.Path; Score = $r.Score; Tier = 'related' })
    }
    foreach ($p in $pen) {
        if (-not $reverseMap.ContainsKey($p.Path)) { $reverseMap[$p.Path] = New-Object System.Collections.ArrayList }
        [void]$reverseMap[$p.Path].Add(@{ Stem = $t.Stem; Path = $t.Path; Score = $p.Score; Tier = 'pending' })
    }
}

# ---- Pass 2: bidirectional write-back (also fill reverse refs on non-target side) ----
# Union merge utility
function Merge-WikilinkList($Existing, $NewItems) {
    # Existing: ArrayList or string from frontmatter; NewItems: @(@{Stem=...}, ...)
    $set = New-Object System.Collections.Generic.HashSet[string]
    $out = New-Object System.Collections.ArrayList
    if ($Existing -is [System.Collections.IList] -and $Existing -isnot [string]) {
        foreach ($e in $Existing) {
            $s = [string]$e
            if (-not $set.Contains($s)) {
                [void]$set.Add($s)
                [void]$out.Add($s)
            }
        }
    }
    foreach ($n in $NewItems) {
        $link = "[[$($n.Stem)]]"
        if (-not $set.Contains($link)) {
            [void]$set.Add($link)
            [void]$out.Add($link)
        }
    }
    return ,$out
}

# Path -> note index
$noteByPath = @{}
foreach ($n in $allNotes) { $noteByPath[$n.Path] = $n }

# Write related/pending to each target note + reverse refs to other side
$writeTargets = New-Object System.Collections.Generic.HashSet[string]
foreach ($k in $decisions.Keys) { [void]$writeTargets.Add($k) }
foreach ($k in $reverseMap.Keys) { [void]$writeTargets.Add($k) }

$nWritten = 0
$logs = @()
$todayStr = (Get-Date).ToString('yyyy-MM-dd HH:mm')

foreach ($path in $writeTargets) {
    if (-not $noteByPath.ContainsKey($path)) { continue }
    $note = $noteByPath[$path]

    # Aggregate related/pending candidates for this note
    $newRel = New-Object System.Collections.ArrayList
    $newPen = New-Object System.Collections.ArrayList

    if ($decisions.ContainsKey($path)) {
        foreach ($r in $decisions[$path].Related) { [void]$newRel.Add($r) }
        foreach ($p in $decisions[$path].Pending) { [void]$newPen.Add($p) }
    }
    if ($reverseMap.ContainsKey($path)) {
        foreach ($rev in $reverseMap[$path]) {
            if ($rev.Tier -eq 'related') { [void]$newRel.Add($rev) }
            else { [void]$newPen.Add($rev) }
        }
    }

    # Stem dedup (if a link is in related, do not duplicate to pending)
    $relStems = New-Object System.Collections.Generic.HashSet[string]
    foreach ($r in $newRel) { [void]$relStems.Add($r.Stem) }
    $newPenFiltered = @($newPen | Where-Object { -not $relStems.Contains($_.Stem) })

    $existingRel = if ($note.Front.Contains('related')) { $note.Front['related'] } else { @() }
    $existingPen = if ($note.Front.Contains('related_pending')) { $note.Front['related_pending'] } else { @() }

    $mergedRel = Merge-WikilinkList $existingRel $newRel
    $mergedPen = Merge-WikilinkList $existingPen $newPenFiltered

    # Promote: if a link is in related, drop it from pending
    $relLinkSet = New-Object System.Collections.Generic.HashSet[string]
    foreach ($l in $mergedRel) { [void]$relLinkSet.Add([string]$l) }
    $mergedPenFinal = New-Object System.Collections.ArrayList
    foreach ($l in $mergedPen) {
        if (-not $relLinkSet.Contains([string]$l)) { [void]$mergedPenFinal.Add($l) }
    }

    # Detect change (force array context with @() for StrictMode compatibility)
    $relChanged = (@($mergedRel).Count -ne @($existingRel).Count) -or
                  (@(Compare-Object @($existingRel | ForEach-Object { [string]$_ }) @($mergedRel | ForEach-Object { [string]$_ })).Count -gt 0)
    $penChanged = (@($mergedPenFinal).Count -ne @($existingPen).Count) -or
                  (@(Compare-Object @($existingPen | ForEach-Object { [string]$_ }) @($mergedPenFinal | ForEach-Object { [string]$_ })).Count -gt 0)

    if ((-not $relChanged) -and (-not $penChanged)) {
        # claudian_last_run is updated only on target side
        if (-not $decisions.ContainsKey($path)) { continue }
    }

    # Build new frontmatter
    $newFront = [ordered]@{}
    foreach ($k in $note.Front.Keys) {
        if ($k -in @('related', 'related_pending', 'claudian_last_run')) { continue }
        $newFront[$k] = $note.Front[$k]
    }
    if ($mergedRel.Count -gt 0)        { $newFront['related']         = $mergedRel }
    if ($mergedPenFinal.Count -gt 0)   { $newFront['related_pending'] = $mergedPenFinal }
    if ($decisions.ContainsKey($path)) { $newFront['claudian_last_run'] = $nowIso }
    elseif ($note.Front.Contains('claudian_last_run')) {
        $newFront['claudian_last_run'] = $note.Front['claudian_last_run']
    }

    $newFrontText = Serialize-Frontmatter $newFront
    $bodyTrimmed = $note.Body.TrimStart("`r", "`n")
    $newContent = $newFrontText + "`n" + $bodyTrimmed

    $relRel = $path.Substring($VAULT.Length).TrimStart('\','/').Replace('\','/')
    $msg = "$relRel -> related: $($mergedRel.Count), pending: $($mergedPenFinal.Count)"

    if ($PSCmdlet.ShouldProcess($path, "Update frontmatter ($msg)")) {
        Write-NoBOM $path $newContent
        Write-Host "  [WRITE] $msg" -ForegroundColor Green
        $nWritten++
        $logs += "$todayStr | wikilink-batch | $msg"
    } else {
        Write-Host "  [WHATIF] $msg" -ForegroundColor Cyan
    }
}

# Append to log.md only when there were writes
if ($logs -and -not $isDryRun) {
    Append-NoBOM $LOG_FILE (($logs -join "`n") + "`n")
}

Write-Host ""
Write-Host "=== wikilink-batch done: target=$($targetNotes.Count), written=$nWritten ==="
exit 0
