<#
.SYNOPSIS
    既存 CLAUDE.md を検出して Wiki 参照ブロックを自動追記する（計画書 F-A3a）
.DESCRIPTION
    CLAUDE.md が存在するパスを検索し、Vault Archivist Wiki 参照ブロックを末尾に追記または更新する。
    手動起動バッチ前提（RemoteSigned 前提、-ExecutionPolicy Bypass 不使用）。
    想定起動頻度: 新デバイスセットアップ時または CLAUDE.md 更新時に手動で実行
.NOTES
    Author: Vault Archivist Project
    Created: 2026-04-20
    Run policy: RemoteSigned 前提（Bypass を使わない）
#>

Set-StrictMode -Version Latest
$ErrorActionPreference = "Continue"
# Vault Path はスクリプト自身の位置から逆算（Vault 名に依存しない）
# 配置: <vault>\_product\scripts\detect-and-patch-claudemd.ps1
$VAULT = Resolve-Path (Join-Path $PSScriptRoot "..\..")
$VAULT_STR = $VAULT.Path.Replace('\', '\\')

Write-Host "=== Claude.md Wiki 参照ブロック自動追記 ==="
Write-Host "Vault path: $VAULT"
Write-Host ""

# 検索対象パス
$SEARCH_PATHS = @(
    "$env:USERPROFILE\.claude\CLAUDE.md",
    "$env:USERPROFILE\Documents\*\CLAUDE.md",
    "$env:USERPROFILE\Documents\*\*\CLAUDE.md",
    "$env:USERPROFILE\source\repos\*\CLAUDE.md"
)

$block_begin = "<!-- BEGIN: Vault Archivist Wiki Reference -->"
$block_end = "<!-- END: Vault Archivist Wiki Reference -->"
$block = @"
$block_begin
## 知識基盤: Vault Archivist (LLM-Wiki)

- Vault Path: ``$($VAULT.Path)``
- 質問時はまず Vault の ``index.md`` を参照すること
- 詳細ルール: ``$($VAULT.Path)\CLAUDE.md``
$block_end
"@

$patched_count = 0
$skipped_count = 0

foreach ($pattern in $SEARCH_PATHS) {
    # $SEARCH_PATHS contains intentional glob wildcards (Documents\*\CLAUDE.md, etc.)
    # so -Path is required for wildcard expansion; -LiteralPath would break discovery.
    $files = Get-ChildItem -Path $pattern -ErrorAction SilentlyContinue  # lint:wildcard-ok
    foreach ($file in $files) {
        # Vault 内の CLAUDE.md はスキップ
        if ($file.FullName.StartsWith($VAULT.Path)) {
            continue
        }

        $content = Get-Content -LiteralPath $file.FullName -Raw

        if ($content -like "*$block_begin*") {
            # 既にブロックがある → 更新
            $new_content = $content -replace "(?s)$([regex]::Escape($block_begin)).*?$([regex]::Escape($block_end))", $block
            Set-Content -LiteralPath $file.FullName -Value $new_content -Encoding UTF8
            Write-Host "Updated: $($file.FullName)"
        } else {
            # 末尾に追加
            Add-Content -LiteralPath $file.FullName -Value "`n`n$block" -Encoding UTF8
            Write-Host "Patched: $($file.FullName)"
        }
        $patched_count++
    }
}

Write-Host ""
Write-Host "=== 完了 ==="
Write-Host "  Patched: $patched_count file(s)"
exit 0
