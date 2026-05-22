<#
.SYNOPSIS
    Vault の Git 初期化とデイリー自動コミットを行う
.DESCRIPTION
    .git が未作成なら初期化し、変更がある場合に "auto: daily commit" メッセージでコミットする。
    手動起動バッチ前提（RemoteSigned 前提、-ExecutionPolicy Bypass 不使用）。
    想定起動頻度: デイリーコミットを手動で実行したいときに使用
.NOTES
    Author: Vault Archivist Project
    Created: 2026-04-20
    Run policy: RemoteSigned 前提（Bypass を使わない）
#>

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$VAULT = Join-Path $env:USERPROFILE "Obsidian-Top"

Push-Location $VAULT
try {
    if (-not (Test-Path -LiteralPath (Join-Path $VAULT ".git"))) {
        Write-Host "Initializing git repository..."
        git init
        git config core.autocrlf false

        $gi = ".obsidian/workspace.json`n" +
              ".obsidian/workspace-mobile.json`n" +
              ".obsidian/cache`n" +
              ".trash/`n" +
              "*.tmp`n"
        [System.IO.File]::WriteAllText(
            (Join-Path $VAULT ".gitignore"), $gi,
            [System.Text.UTF8Encoding]::new($false)
        )
        Write-Host ".gitignore created."
    }

    $status = git status --porcelain 2>&1
    if (-not $status) {
        Write-Host "No changes. Skipping commit."
        exit 0
    }

    git add -A
    $stamp = Get-Date -Format "yyyy-MM-dd HH:mm"
    git commit -m "auto: daily commit $stamp"
    Write-Host "Committed: $stamp"

} catch {
    Write-Warning "Git error: $_"
    exit 1
} finally {
    Pop-Location
}
exit 0
