<#
.SYNOPSIS
    output/ フォルダを整理する: meta.md 作成・月別整理・index.md 更新
.DESCRIPTION
    output/ ルート直下のファイルを月別サブフォルダに移動し、meta.md を自動生成して index.md を更新する。
    手動起動バッチ前提（RemoteSigned 前提、-ExecutionPolicy Bypass 不使用）。
    想定起動頻度: output/ に新規成果物を追加したときに手動で実行
.NOTES
    Author: Vault Archivist Project
    Created: 2026-04-20
    Run policy: RemoteSigned 前提（Bypass を使わない）
#>

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$VAULT   = Join-Path $env:USERPROFILE "Obsidian-Top"
$OUTPUT  = Join-Path $VAULT "output"
$LOGFILE = Join-Path $VAULT "log.md"

$now    = Get-Date -Format "yyyy-MM-dd HH:mm"
$ym     = Get-Date -Format "yyyy-MM"
$today  = Get-Date -Format "yyyy-MM-dd"

if (-not (Test-Path -LiteralPath $OUTPUT)) { New-Item -ItemType Directory -Path $OUTPUT -Force | Out-Null }

$monthDir = Join-Path $OUTPUT $ym
if (-not (Test-Path -LiteralPath $monthDir)) {
    New-Item -ItemType Directory -Path $monthDir -Force | Out-Null
    Add-Content -LiteralPath $LOGFILE -Value "$now | output-manage | created month dir: output\$ym" -Encoding UTF8
}

$rootFiles = Get-ChildItem -LiteralPath $OUTPUT -File -ErrorAction SilentlyContinue |
    Where-Object { $_.Extension -match '\.(md|pdf|zip|docx|xlsx|pptx)$' }

foreach ($f in $rootFiles) {
    $dest = Join-Path $monthDir $f.Name
    if (-not (Test-Path -LiteralPath $dest)) {
        Move-Item -LiteralPath $f.FullName -Destination $dest
        Add-Content -LiteralPath $LOGFILE -Value "$now | output-manage | moved $($f.Name) -> output\$ym\" -Encoding UTF8
    }
}

$allFiles = Get-ChildItem -LiteralPath $OUTPUT -Recurse -File -ErrorAction SilentlyContinue |
    Where-Object { $_.Extension -ne ".md" -or $_.Name -notlike "*_meta.md" }

function Find-PrevVersion([string]$BaseName, [string]$CurrentPath) {
    # Extract base name without date prefix and version suffix
    # e.g. "2026-04-20_操作マニュアル_v2.0" -> "操作マニュアル"
    $stripped = $BaseName -replace '^\d{4}-\d{2}-\d{2}_', '' -replace '_v[\d.]+$', ''
    $allMetas = Get-ChildItem -LiteralPath $OUTPUT -Recurse -Filter "*_meta.md" -ErrorAction SilentlyContinue |
        Where-Object { $_.FullName -ne $CurrentPath }
    $candidates = $allMetas | Where-Object {
        $n = $_.Name -replace '_meta\.md$', ''
        $n = $n -replace '^\d{4}-\d{2}-\d{2}_', '' -replace '_v[\d.]+$', ''
        $n -eq $stripped
    } | Sort-Object LastWriteTime -Descending
    if ($candidates) { return $candidates[0].Name } else { return "null" }
}

foreach ($f in $allFiles) {
    $metaName = [System.IO.Path]::GetFileNameWithoutExtension($f.Name) + "_meta.md"
    $metaPath = Join-Path $f.DirectoryName $metaName
    if (-not (Test-Path -LiteralPath $metaPath)) {
        $title    = [System.IO.Path]::GetFileNameWithoutExtension($f.Name)
        $verMatch = [regex]::Match($title, '_v([\d.]+)$')
        $version  = if ($verMatch.Success) { "v" + $verMatch.Groups[1].Value } else { "v1.0" }
        $prev     = Find-PrevVersion $title $metaPath

        $meta  = "---`n"
        $meta += "title: $title`n"
        $meta += "version: $version`n"
        $meta += "created: ${today}T00:00:00`n"
        $meta += "creator: auto`n"
        $meta += "status: draft`n"
        $meta += "reviewer: null`n"
        $meta += "related_wiki: []`n"
        $meta += "supersedes: $prev`n"
        $meta += "tags: [output]`n"
        $meta += "---`n`n"
        $meta += "# $title (Output Meta)`n`n"
        $meta += "## 概要`n`n（記入してください）`n`n"
        $meta += "## 状態遷移`n`n"
        $meta += "| 日付 | 状態 | 備考 |`n|------|------|------|`n| $today | draft | 自動生成 |`n"

        [System.IO.File]::WriteAllText($metaPath, $meta, [System.Text.UTF8Encoding]::new($false))
        $msg = if ($prev -ne "null") { "meta.md created for $($f.Name) (supersedes: $prev)" } else { "meta.md created for $($f.Name)" }
        Add-Content -LiteralPath $LOGFILE -Value "$now | output-manage | $msg" -Encoding UTF8
    }
}

$indexPath = Join-Path $OUTPUT "index.md"
$idxLines  = @("# Output Index", "", "| ファイル | 作成日 | 状態 |", "|---------|--------|------|")

$metas = Get-ChildItem -LiteralPath $OUTPUT -Recurse -Filter "*_meta.md" -ErrorAction SilentlyContinue |
    Sort-Object LastWriteTime -Descending

foreach ($m in $metas) {
    $c = [System.IO.File]::ReadAllText($m.FullName, [System.Text.Encoding]::UTF8)
    $titleMatch  = [regex]::Match($c, 'title:\s*(.+)')
    $statusMatch = [regex]::Match($c, 'status:\s*(.+)')
    $dateMatch   = [regex]::Match($c, 'created:\s*(\d{4}-\d{2}-\d{2})')
    $t = if ($titleMatch.Success)  { $titleMatch.Groups[1].Value.Trim() }  else { $m.BaseName }
    $s = if ($statusMatch.Success) { $statusMatch.Groups[1].Value.Trim() } else { "-" }
    $d = if ($dateMatch.Success)   { $dateMatch.Groups[1].Value }           else { "-" }
    $rel = $m.FullName.Replace($OUTPUT + "\", "").Replace("\", "/")
    $idxLines += "| [[$rel]] | $d | $s |"
}

[System.IO.File]::WriteAllText($indexPath, ($idxLines -join "`n"), [System.Text.UTF8Encoding]::new($false))
Add-Content -LiteralPath $LOGFILE -Value "$now | output-manage | index.md updated ($($metas.Count) items)" -Encoding UTF8
Write-Host "output-manage: done. $($metas.Count) output item(s) indexed."
exit 0
