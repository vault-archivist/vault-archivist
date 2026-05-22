<#
.SYNOPSIS
    このマシン (Win) をサブ環境としてセットアップする。
.DESCRIPTION
    - actions/*.bat / .command を全削除（ランチャー消去）
    - _product/launchers/common/operations-menu-sub.{md,ja.md} を actions/operations-menu.{md,ja.md} に配置（英日両方、bilingual switcher リンクを書換）
    - _instance/master.json は変更しない（マスターは他デバイスのまま）

    バッチ実行を物理的に不可にする。閲覧サブ運用に切り替わる。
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

$LAUNCHERS_COMMON = Join-Path $VAULT "_product\launchers\common"
$ACTIONS = Join-Path $VAULT "actions"

Write-Host "=== apply-sub-mode.ps1 (Win) ==="
Write-Host "VAULT: $VAULT"
Write-Host ""

# 1. actions/*.bat / .command を全削除 + 既存 operations-menu.{md,ja.md} もクリア
Write-Host "[1/2] Clearing actions/ launchers..."
if (Test-Path -LiteralPath $ACTIONS) {
    $removed = 0
    Get-ChildItem -LiteralPath $ACTIONS -File -ErrorAction SilentlyContinue | Where-Object {
        $_.Extension -in @('.bat', '.command') -or $_.Name -eq 'operations-menu.ja.md' -or $_.Name -eq 'operations-menu.md'
    } | ForEach-Object {
        Remove-Item -LiteralPath $_.FullName -Force
        $removed++
    }
    Write-Host ("      removed $removed launcher files")
} else {
    New-Item -ItemType Directory -Path $ACTIONS -Force | Out-Null
}

# 2. operations-menu-sub.{md,ja.md} を actions/operations-menu.{md,ja.md} に配置（英日両方、bilingual switcher リンクを書換）
Write-Host "[2/2] Installing operations-menu-sub.{md,ja.md} as actions/operations-menu.{md,ja.md}..."
# 日本語版: bilingual switcher の英語版リンクを actions/ 内ファイル名に書換
$srcJa = Join-Path $LAUNCHERS_COMMON "operations-menu-sub.ja.md"
$dstJa = Join-Path $ACTIONS "operations-menu.ja.md"
(Get-Content -LiteralPath $srcJa -Raw -Encoding UTF8) `
    -replace '\(operations-menu-sub\.md\)', '(operations-menu.md)' |
    Set-Content -LiteralPath $dstJa -Encoding UTF8 -NoNewline
# 英語版: bilingual switcher の日本語版リンクを actions/ 内ファイル名に書換
$srcEn = Join-Path $LAUNCHERS_COMMON "operations-menu-sub.md"
$dstEn = Join-Path $ACTIONS "operations-menu.md"
(Get-Content -LiteralPath $srcEn -Raw -Encoding UTF8) `
    -replace '\(operations-menu-sub\.ja\.md\)', '(operations-menu.ja.md)' |
    Set-Content -LiteralPath $dstEn -Encoding UTF8 -NoNewline
Write-Host "      installed: operations-menu.ja.md (Japanese) + operations-menu.md (English)"

Write-Host ""
Write-Host "=== Sub mode applied ==="
Write-Host ""
Write-Host "Note: _instance/master.json は変更されていません。"
Write-Host "      実際のマスターは他デバイス（あるいは未指定）です。"
exit 0
