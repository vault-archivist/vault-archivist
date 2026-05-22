<#
.SYNOPSIS
    atomic notes を統合して章本文を Claude CLI で AI 生成 (Win 版)

.DESCRIPTION
    前段の atomic-to-systemic-batch.ps1 が生成した
    wiki/systemic/{domain}/.proposals/_assignment.json を読み込み、
    各章にアサインされた atomic notes を Claude CLI に渡して章本文を統合生成する。
    出力は wiki/systemic/{domain}/.proposals/{NN}_{name}.md.synthesized に保存。
    既存の .suggested (atomic-to-systemic-batch の章スタブ) とは別ファイル。

.PARAMETER Domain
    対象ドメイン: ai / project-management / career-development / core-skills / all
    default: all

.PARAMETER Chapter
    特定章のみ実行 (例: "01")。指定なし時は全章

.PARAMETER DryRun
    Claude を呼ばずに「何を生成するか」だけ表示

.PARAMETER MaxChars
    1 章あたりに渡す atomic 本文の合計最大文字数 (default: 12000)

.EXAMPLE
    .\atomic-to-systemic-synthesize.ps1 -Domain ai
    .\atomic-to-systemic-synthesize.ps1 -Domain all -DryRun
    .\atomic-to-systemic-synthesize.ps1 -Domain ai -Chapter "01"

.NOTES
    Author: Vault Archivist project
    Created: 2026-05-16
#>
[CmdletBinding()]
param(
    [ValidateSet('ai','project-management','career-development','core-skills','all')]
    [string]$Domain = 'all',
    [string]$Chapter = '',
    [switch]$DryRun,
    [int]$MaxChars = 12000
)

$ErrorActionPreference = 'Stop'
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Definition
$VAULT = Resolve-Path (Join-Path $ScriptDir '..\..\..\..')
$WIKI_ATOMIC = Join-Path $VAULT 'wiki\atomic'
$WIKI_SYSTEMIC = Join-Path $VAULT 'wiki\systemic'
$PROMPTS_FILE = Join-Path $ScriptDir '..\prompts\chapter-synthesis.txt'
$LOG_FILE = Join-Path $VAULT 'log.md'
$SHARED_DIR = Join-Path $VAULT '_product\scripts'

. (Join-Path $SHARED_DIR 'Invoke-ClaudeCli.ps1')

# --- Load prompt dictionary (B 方式) ---
function Get-Prompt {
    param([string]$Key)
    $content = Get-Content -LiteralPath $PROMPTS_FILE -Raw -Encoding UTF8
    $marker = "@@$Key"
    $idx = $content.IndexOf($marker)
    if ($idx -lt 0) { return '' }
    $start = $idx + $marker.Length
    $rest = $content.Substring($start)
    # Find next @@ marker
    $nextIdx = $rest.IndexOf("`n@@")
    if ($nextIdx -ge 0) {
        $rest = $rest.Substring(0, $nextIdx)
    }
    return $rest.Trim()
}

$SystemPrompt = Get-Prompt 'system_prompt'
$UserPromptTemplate = Get-Prompt 'user_prompt'
$MsgNoAssignment = Get-Prompt 'msg_no_assignment'
$MsgNoAtomic = Get-Prompt 'msg_no_atomic_for_chapter'
$MsgClaudeFail = Get-Prompt 'msg_claude_call_failed'
$MsgDone = Get-Prompt 'msg_synthesis_done'
$MsgSummary = Get-Prompt 'msg_summary'

# --- Determine target domains ---
if ($Domain -eq 'all') {
    $TargetDomains = @('ai','project-management','career-development','core-skills')
} else {
    $TargetDomains = @($Domain)
}

$now = Get-Date -Format 'yyyy-MM-dd HH:mm'
$today = Get-Date -Format 'yyyy-MM-dd'

Write-Host "=== atomic-to-systemic-synthesize.ps1 ==="
Write-Host "Domain: $Domain"
if ($Chapter) { Write-Host "Chapter filter: $Chapter" }
if ($DryRun) { Write-Host "(dry-run mode)" }
Write-Host ""

$totalChapters = 0
$failedChapters = 0

foreach ($dom in $TargetDomains) {
    $DomainDir = Join-Path $WIKI_SYSTEMIC $dom
    $ProposalsDir = Join-Path $DomainDir '.proposals'
    $AssignmentJson = Join-Path $ProposalsDir '_assignment.json'

    if (-not (Test-Path -LiteralPath $AssignmentJson)) {
        Write-Host "[$dom] $MsgNoAssignment"
        continue
    }

    Write-Host "[$dom] processing _assignment.json ..."

    try {
        $assignment = Get-Content -LiteralPath $AssignmentJson -Raw -Encoding UTF8 | ConvertFrom-Json
    } catch {
        Write-Warning "  failed to parse $AssignmentJson : $_"
        continue
    }

    # Build map of chapter -> [atomic stems], filtered by current domain
    $byChapter = @{}
    foreach ($a in $assignment.assignments) {
        if (-not $a.chapter) { continue }
        if (-not ($a.domains -contains $dom)) { continue }
        if (-not $byChapter.ContainsKey($a.chapter)) { $byChapter[$a.chapter] = @() }
        $byChapter[$a.chapter] += $a.stem
    }

    if ($byChapter.Count -eq 0) {
        Write-Host "  no chapter assignments for domain $dom"
        continue
    }

    foreach ($ch_key in $byChapter.Keys | Sort-Object) {
        # Parse chapter NN and name
        if ($ch_key -match '^(\d+)_(.+)$') {
            $ch_num = $matches[1]
            $ch_name = $matches[2]
        } else {
            $ch_num = ''
            $ch_name = $ch_key
        }

        # Chapter filter
        if ($Chapter -and $ch_num -ne $Chapter) { continue }

        $totalChapters++

        Write-Host ""
        Write-Host "  [$dom/$ch_key] gathering atomic notes..."

        # Gather atomic note bodies
        $atomicContentSb = New-Object System.Text.StringBuilder
        $n_atomic = 0
        $accumulatedLen = 0
        foreach ($stem in $byChapter[$ch_key]) {
            # Find atomic note by stem
            $matches = Get-ChildItem -LiteralPath $WIKI_ATOMIC -Recurse -File -Filter "$stem.md" -ErrorAction SilentlyContinue
            if (-not $matches -or $matches.Count -eq 0) {
                Write-Warning "    atomic note not found for stem: $stem"
                continue
            }
            $atomic_path = $matches[0].FullName
            $body = Get-Content -LiteralPath $atomic_path -Raw -Encoding UTF8

            $available = $MaxChars - $accumulatedLen
            if ($available -le 100) {
                Write-Host "    (max-chars reached, skipping remaining atomic notes)"
                break
            }
            if ($body.Length -gt $available) {
                $body = $body.Substring(0, $available) + "... (truncated)"
            }

            [void]$atomicContentSb.AppendLine()
            [void]$atomicContentSb.AppendLine('---')
            [void]$atomicContentSb.AppendLine()
            [void]$atomicContentSb.AppendLine("## Atomic note: $stem")
            [void]$atomicContentSb.AppendLine()
            [void]$atomicContentSb.AppendLine($body)
            $accumulatedLen = $atomicContentSb.Length
            $n_atomic++
        }

        if ($n_atomic -eq 0) {
            $msgNoAtomicResolved = $MsgNoAtomic -replace '\{chapter_name\}', $ch_name
            Write-Host "    $msgNoAtomicResolved"
            continue
        }

        $atomicContent = $atomicContentSb.ToString()
        Write-Host "    atomic notes: $n_atomic, content length: $($atomicContent.Length)"

        # v6.0 仕様 (案 A): 直接 wiki/systemic/{domain}/{NN}_{name}.md に配置
        $outputPath  = Join-Path $DomainDir "$ch_key.md"
        $existedBefore = Test-Path -LiteralPath $outputPath
        $actionLabel = if ($existedBefore) { "updated" } else { "created" }

        if ($DryRun) {
            Write-Host "    (dry-run) would $actionLabel: $outputPath"
            continue
        }

        # Build user prompt by template substitution
        $userPrompt = $UserPromptTemplate `
            -replace '\{domain_name\}', $dom `
            -replace '\{chapter_name\}', $ch_name `
            -replace '\{chapter_number\}', $ch_num

        # Call Claude CLI
        Write-Host "    calling Claude CLI..."
        try {
            $claudeOutput = Invoke-ClaudeCli -Prompt $userPrompt -SystemPrompt $SystemPrompt -ExternalContent $atomicContent -TimeoutSec 120
        } catch {
            Write-Warning "    $MsgClaudeFail $_"
            $failedChapters++
            continue
        }

        if (-not $claudeOutput) {
            Write-Warning "    $MsgClaudeFail (empty output)"
            $failedChapters++
            continue
        }

        # Write output with frontmatter (直接 wiki/systemic/{domain}/ に配置、案 A)
        # 既存ファイルがあれば上書き (v1.0.0 launch では単純上書き、洗練されたマージは BL-39 案 B 検討)
        $sb = New-Object System.Text.StringBuilder
        [void]$sb.AppendLine('---')
        [void]$sb.AppendLine("title: `"$ch_num $ch_name`"")
        [void]$sb.AppendLine('type: chapter')
        [void]$sb.AppendLine("domain: $dom")
        [void]$sb.AppendLine("chapter: $ch_key")
        [void]$sb.AppendLine("atomic_count: $n_atomic")
        [void]$sb.AppendLine("generated_at: `"$now`"")
        [void]$sb.AppendLine('generator: atomic-to-systemic-synthesize')
        [void]$sb.AppendLine('review_status: auto-adopted')
        [void]$sb.AppendLine("tags: [systemic, $dom, synthesis, ai-generated]")
        [void]$sb.AppendLine('---')
        [void]$sb.AppendLine('')
        [void]$sb.AppendLine("> **Auto-adopted chapter synthesis** (AI 統合執筆、案 A 自動採用)。信頼度 >= 0.8 の atomic 群から生成。問題箇所は本ファイルを直接修正または削除。変更サマリは ``.proposals/_change-log_*.md`` を参照。")
        [void]$sb.AppendLine('')
        [void]$sb.AppendLine($claudeOutput)

        $utf8NoBom = New-Object System.Text.UTF8Encoding $false
        [System.IO.File]::WriteAllText($outputPath, $sb.ToString(), $utf8NoBom)

        Write-Host "    $MsgDone $outputPath ($actionLabel)"

        # Append to _change-log_{YYYY-MM-DD}.md (案 A: 月次事後確認用)
        $changeLogPath = Join-Path $ProposalsDir "_change-log_$today.md"
        $clEntry = New-Object System.Text.StringBuilder
        if (-not (Test-Path -LiteralPath $changeLogPath)) {
            [void]$clEntry.AppendLine('---')
            [void]$clEntry.AppendLine("title: `"Change log $today ($dom)`"")
            [void]$clEntry.AppendLine('type: change-log')
            [void]$clEntry.AppendLine("domain: $dom")
            [void]$clEntry.AppendLine("date: $today")
            [void]$clEntry.AppendLine('---')
            [void]$clEntry.AppendLine('')
            [void]$clEntry.AppendLine("# Change log $today — $dom")
            [void]$clEntry.AppendLine('')
            [void]$clEntry.AppendLine('atomic-to-systemic-synthesize の実行で `wiki/systemic/' + $dom + '/` 配下に追加・更新された章の一覧 (案 A 自動採用、月次事後確認用)。')
            [void]$clEntry.AppendLine('')
            [void]$clEntry.AppendLine('## Changes')
            [void]$clEntry.AppendLine('')
        }
        [void]$clEntry.AppendLine("- **$actionLabel**: [[$ch_key]] (atomic_count: $n_atomic, generated_at: $now)")
        if ($existedBefore) {
            [void]$clEntry.AppendLine('  - 既存ファイルを上書き。問題があれば git history から rollback または手動修正。')
        }

        if (-not (Test-Path -LiteralPath $changeLogPath)) {
            [System.IO.File]::WriteAllText($changeLogPath, $clEntry.ToString(), $utf8NoBom)
        } else {
            [System.IO.File]::AppendAllText($changeLogPath, $clEntry.ToString(), $utf8NoBom)
        }
    }
}

Write-Host ""
$summaryLine = $MsgSummary `
    -replace '\{chapter_count\}', $totalChapters `
    -replace '\{failed_count\}', $failedChapters
Write-Host $summaryLine

# Append to log.md
$logLine = "$now | atomic-to-systemic-synthesize | total=$totalChapters failed=$failedChapters domain=$Domain"
Add-Content -LiteralPath $LOG_FILE -Value $logLine -Encoding UTF8

if ($failedChapters -gt 0) { exit 1 }
exit 0
