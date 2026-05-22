<#
.SYNOPSIS
    ゲートウェイフォルダ（~/Obsidian-Inbox）のファイルを raw/inbox/ に移動する
.DESCRIPTION
    ~/Obsidian-Inbox に投入されたファイルを Vault の raw/inbox/ に移動し log.md に記録する。
    手動起動バッチ前提（RemoteSigned 前提、-ExecutionPolicy Bypass 不使用）。
    想定起動頻度: 必要時に手動で実行
.NOTES
    Author: Vault Archivist Project
    Created: 2026-04-23
    Run policy: RemoteSigned 前提（Bypass を使わない）
#>

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$VAULT    = Join-Path $env:USERPROFILE "Obsidian-Top"
$GATEWAY  = Join-Path $env:USERPROFILE "Obsidian-Inbox"
$INBOX    = Join-Path $VAULT "raw\inbox"
$LOG_FILE = Join-Path $VAULT "log.md"

function Append-NoBOM([string]$Path, [string]$Content) {
    [System.IO.File]::AppendAllText($Path, $Content, [System.Text.UTF8Encoding]::new($false))
}

function Unique-Dest([string]$Dir, [string]$Name) {
    $p = Join-Path $Dir $Name
    if (-not (Test-Path -LiteralPath $p)) { return $p }
    $b = [IO.Path]::GetFileNameWithoutExtension($Name)
    $e = [IO.Path]::GetExtension($Name)
    $i = 1
    do { $p = Join-Path $Dir "${b}_${i}${e}"; $i++ } while (Test-Path -LiteralPath $p)
    return $p
}

function Move-GatewayFiles {
    if (-not (Test-Path -LiteralPath $GATEWAY)) { return 0 }
    $files = Get-ChildItem -LiteralPath $GATEWAY -File
    if (-not $files) { return 0 }

    $today = Get-Date -Format "yyyy-MM-dd"
    $now   = Get-Date -Format "HH:mm"
    $count = 0

    foreach ($f in $files) {
        $dest = Unique-Dest $INBOX $f.Name
        Move-Item -LiteralPath $f.FullName -Destination $dest -Force
        Append-NoBOM $LOG_FILE "$today $now | gateway | $($f.Name) -> raw/inbox/`n"
        $count++
    }
    return $count
}

# Ensure gateway folder exists
if (-not (Test-Path -LiteralPath $GATEWAY)) {
    New-Item -ItemType Directory -Path $GATEWAY -Force | Out-Null
}

try {
    $moved = Move-GatewayFiles
    Write-Host "gateway-watch: $moved file(s) moved to inbox."
    exit 0
}
catch {
    Write-Host "ERROR: $_"
    exit 1
}
