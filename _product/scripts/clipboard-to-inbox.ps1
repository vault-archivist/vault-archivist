<#
.SYNOPSIS
    クリップボード内容を raw/inbox/ に保存する
.DESCRIPTION
    クリップボードのテキストを .md ファイルとして Vault の raw/inbox/ に保存する。
    AutoHotkey ホットキー（Ctrl+Alt+I）経由または手動で実行。
    手動起動バッチ前提（RemoteSigned 前提、-ExecutionPolicy Bypass 不使用）。
    想定起動頻度: クリップボード内容を inbox に投入したいときに実行
.NOTES
    Author: Vault Archivist Project
    Created: 2026-04-20
    Run policy: RemoteSigned 前提（Bypass を使わない）
    Hotkey: Ctrl+Alt+I (_product/scripts/inbox-hotkey.ahk 経由)
    Mac equiv: _product/scripts/clipboard-to-inbox.sh
#>

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$VAULT = Join-Path $env:USERPROFILE "Obsidian-Top"
$INBOX = Join-Path $VAULT "raw\inbox"

if (-not (Test-Path -LiteralPath $INBOX)) {
    New-Item -ItemType Directory -Path $INBOX -Force | Out-Null
}

try {
    $content = Get-Clipboard -Raw
} catch {
    $content = (Get-Clipboard) -join "`n"
}

if (-not $content -or $content.Trim() -eq "") {
    [System.Windows.Forms.MessageBox]::Show("Clipboard is empty.", "Obsidian Inbox", 0, 48) | Out-Null
    exit 1
}

$now = Get-Date
$timestamp = $now.ToString("yyyy-MM-dd_HH-mm")

$lines = $content -split "`n"
$firstLine = ($lines | Where-Object { $_.Trim() -ne "" } | Select-Object -First 1).Trim()
$firstLine = $firstLine -replace '^#+\s*', ''

$safeTitle = ($firstLine -replace '[/\\:*?"<>|]', '_').Trim('_').Trim()
if ($safeTitle.Length -gt 40) { $safeTitle = $safeTitle.Substring(0, 40) }
if (-not $safeTitle) { $safeTitle = "untitled" }

$filename = "${timestamp}_clip_${safeTitle}.md"
$outPath = Join-Path $INBOX $filename

[System.IO.File]::WriteAllText($outPath, $content, [System.Text.UTF8Encoding]::new($false))

Add-Type -AssemblyName System.Windows.Forms -ErrorAction SilentlyContinue
[System.Windows.Forms.MessageBox]::Show("Saved: raw/inbox/$filename", "Obsidian Inbox", 0, 64) | Out-Null
exit 0
