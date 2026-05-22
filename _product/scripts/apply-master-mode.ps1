<#
.SYNOPSIS
    このマシン (Win) をマスター環境としてセットアップする。
.DESCRIPTION
    - _instance/master.json を自デバイスに更新
    - _product/launchers/win/*.bat を actions/ にコピー
    - _product/launchers/common/operations-menu-master-win.{md,ja.md} を actions/operations-menu.{md,ja.md} に配置（英日両方、bilingual switcher リンクを書換）

    モード切替なので冪等。既存 actions/ は上書きされる。
.NOTES
    Author: Vault Archivist Project
    Created: 2026-05-12
    Run policy: RemoteSigned
#>
[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$SCRIPT_DIR = $PSScriptRoot
$VAULT = Split-Path -Parent (Split-Path -Parent $SCRIPT_DIR)

$LAUNCHERS_WIN = Join-Path $VAULT "_product\launchers\win"
$LAUNCHERS_COMMON = Join-Path $VAULT "_product\launchers\common"
$ACTIONS = Join-Path $VAULT "actions"
$INSTANCE = Join-Path $VAULT "_instance"
$MASTER_JSON = Join-Path $INSTANCE "master.json"

$device = $env:COMPUTERNAME
$today = (Get-Date).ToString('yyyy-MM-dd')

Write-Host "=== apply-master-mode.ps1 (Win) ==="
Write-Host "Device: $device"
Write-Host "VAULT: $VAULT"
Write-Host ""

# 1. _instance/master.json 更新
Write-Host "[1/3] Updating _instance/master.json..."
if (-not (Test-Path -LiteralPath $INSTANCE)) {
    New-Item -ItemType Directory -Path $INSTANCE -Force | Out-Null
}
$masterObj = [ordered]@{
    master_device = $device
    master_os     = "windows"
    vault_path    = $VAULT
    updated_at    = $today
}
$json = ConvertTo-Json $masterObj -Depth 4
[System.IO.File]::WriteAllText($MASTER_JSON, $json, [System.Text.UTF8Encoding]::new($false))
Write-Host "      master_device: $device"

# 2. actions/ をクリアして Win 用ランチャーをコピー
Write-Host "[2/3] Populating actions/ with Win launchers..."
if (-not (Test-Path -LiteralPath $ACTIONS)) {
    New-Item -ItemType Directory -Path $ACTIONS -Force | Out-Null
}
# Clear existing launchers (preserve nothing — fresh state)
Get-ChildItem -LiteralPath $ACTIONS -File -ErrorAction SilentlyContinue | Where-Object {
    $_.Extension -in @('.bat', '.command') -or $_.Name -eq 'operations-menu.ja.md' -or $_.Name -eq 'operations-menu.md'
} | Remove-Item -Force -ErrorAction SilentlyContinue

# Copy Win .bat
$bats = Get-ChildItem -LiteralPath $LAUNCHERS_WIN -Filter "*.bat" -File
foreach ($b in $bats) {
    Copy-Item -LiteralPath $b.FullName -Destination (Join-Path $ACTIONS $b.Name) -Force
}
Write-Host ("      copied {0} .bat files" -f $bats.Count)

# 3. operations-menu-master-win.{md,ja.md} を actions/operations-menu.{md,ja.md} に配置（英日両方、bilingual switcher リンクを書換）
Write-Host "[3/3] Installing operations-menu-master-win.{md,ja.md} as actions/operations-menu.{md,ja.md}..."
# 日本語版: bilingual switcher の英語版リンクを actions/ 内ファイル名に書換
$srcJa = Join-Path $LAUNCHERS_COMMON "operations-menu-master-win.ja.md"
$dstJa = Join-Path $ACTIONS "operations-menu.ja.md"
(Get-Content -LiteralPath $srcJa -Raw -Encoding UTF8) `
    -replace '\(operations-menu-master-win\.md\)', '(operations-menu.md)' |
    Set-Content -LiteralPath $dstJa -Encoding UTF8 -NoNewline
# 英語版: bilingual switcher の日本語版リンクを actions/ 内ファイル名に書換
$srcEn = Join-Path $LAUNCHERS_COMMON "operations-menu-master-win.md"
$dstEn = Join-Path $ACTIONS "operations-menu.md"
(Get-Content -LiteralPath $srcEn -Raw -Encoding UTF8) `
    -replace '\(operations-menu-master-win\.ja\.md\)', '(operations-menu.ja.md)' |
    Set-Content -LiteralPath $dstEn -Encoding UTF8 -NoNewline
Write-Host "      installed: operations-menu.ja.md (Japanese) + operations-menu.md (English)"

Write-Host ""
Write-Host "=== Master mode applied ==="
Write-Host ""
Write-Host "Next: Obsidian で actions/operations-menu.ja.md (日本語) または actions/operations-menu.md (英語) を開いて運用開始"
exit 0
