<#
.SYNOPSIS
    Windows 側の初回デバイスセットアップを行う
.DESCRIPTION
    必要フォルダ構造の確認・作成、master.json の更新、CLAUDE.md および Claude Desktop MCP 設定の確認を行う。
    手動起動バッチ前提（RemoteSigned 前提、-ExecutionPolicy Bypass 不使用）。
    想定起動頻度: 新デバイス初回セットアップ時に 1 回のみ実行
.NOTES
    Author: Vault Archivist Project
    Created: 2026-04-20
    Run policy: RemoteSigned 前提（Bypass を使わない）
#>

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$VAULT = $PSScriptRoot + "\..\.."
$VAULT = Resolve-Path $VAULT

Write-Host "=== Second Brain - Windows Setup ==="
Write-Host "Vault path: $VAULT"
Write-Host ""

# 1. フォルダ構造確認（既に存在すれば OK）
$REQUIRED_DIRS = @(
    "raw\inbox", "workspace\memos\daily", "workspace\memos\scratch",
    "workspace\files", "raw\dialogue",
    "raw\archive\email", "raw\archive\web", "raw\archive\meetings",
    "raw\archive\files", "raw\archive\voice", "raw\archive\misc",
    "raw\.quarantine",
    "wiki\_unsorted", "wiki\atomic\analysis", "wiki\atomic\decisions", "wiki\atomic\insights", "wiki\systemic",
    "output\archive",
    "evolution\feedback", "evolution\patterns", "evolution\promoted",
    "_planning\archive",
    "_instance\modules\periodic-review",
    ".claude\rules",
    "_product\scripts", "_product\modules", "_product\templates", "_product\policies", "_product\rules",
    "_onboarding", "prompts", "work", ".processed"
)

foreach ($dir in $REQUIRED_DIRS) {
    $path = Join-Path $VAULT $dir
    if (-not (Test-Path -LiteralPath $path)) {
        New-Item -ItemType Directory -Path $path -Force | Out-Null
        Write-Host "Created: $dir"
    }
}
Write-Host "Folder structure: OK"
Write-Host ""

# 1.5. Initialize _instance/ from template
$INSTANCE_INIT = Join-Path $VAULT "_product\templates\_instance-init"
$INSTANCE_DIR = Join-Path $VAULT "_instance"
$master_json_check = Join-Path $INSTANCE_DIR "master.json"
if (-not (Test-Path -LiteralPath $master_json_check)) {
    if (Test-Path -LiteralPath $INSTANCE_INIT) {
        Get-ChildItem -LiteralPath $INSTANCE_INIT -Recurse | ForEach-Object {
            $relPath = $_.FullName.Substring($INSTANCE_INIT.Length).TrimStart('\','/')
            $destPath = Join-Path $INSTANCE_DIR $relPath
            if ($_.PSIsContainer) {
                if (-not (Test-Path -LiteralPath $destPath)) {
                    New-Item -ItemType Directory -Path $destPath -Force | Out-Null
                }
            } else {
                $destDir = Split-Path -Parent $destPath
                if (-not (Test-Path -LiteralPath $destDir)) {
                    New-Item -ItemType Directory -Path $destDir -Force | Out-Null
                }
                Copy-Item -LiteralPath $_.FullName -Destination $destPath -Force
            }
        }
        Write-Host "_instance/ initialized from template"
    } else {
        Write-Warning "_product/templates/_instance-init/ not found, skipping _instance/ init"
    }
} else {
    Write-Host "_instance/master.json already exists, skipping _instance/ init (safe for existing users)"
}
Write-Host ""

# 2. master.json 更新
$master_json_path = Join-Path $VAULT "_instance\master.json"
$hostname = $env:COMPUTERNAME
$now = Get-Date -Format "yyyy-MM-ddTHH:mm:ss"

$master = Get-Content -LiteralPath $master_json_path -Raw | ConvertFrom-Json
$master.current_master.hostname = $hostname
$master.current_master.os = "Windows"
$master.current_master.claim_time = $now
$master.current_master.last_active = $now

$event = [PSCustomObject]@{
    event = "master_claimed"
    host = "Windows ($hostname)"
    timestamp = $now
    note = "Windows PC を正式マスターに確定"
}
$master.history += $event

$master | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $master_json_path -Encoding UTF8
Write-Host "master.json updated: $hostname is now master"
Write-Host ""

# 3. グローバル CLAUDE.md（~/.claude/CLAUDE.md）の存在確認
$home_claude = Join-Path $env:USERPROFILE ".claude\CLAUDE.md"
if (-not (Test-Path -LiteralPath $home_claude)) {
    Write-Host "⚠ ~/.claude/CLAUDE.md が未作成です。"
    Write-Host "  _onboarding\platform\windows-initial-setup.ja.md の Step 6 を参照してください。"
} else {
    Write-Host "~/.claude/CLAUDE.md: OK"
}
Write-Host ""

# 4. MCP 設定の確認（Claude Desktop）
$mcp_path = Join-Path $env:APPDATA "Claude\claude_desktop_config.json"
if (-not (Test-Path -LiteralPath $mcp_path)) {
    Write-Host "⚠ Claude Desktop MCP 設定が未作成です。"
    Write-Host "  _onboarding\platform\windows-initial-setup.ja.md の Step 5 を参照してください。"
} else {
    Write-Host "Claude Desktop MCP config: OK (確認のみ、内容は別途チェック)"
}
Write-Host ""

# 5. 各バッチは手動起動で運用（スケジュールタスクは廃止済み、ガイドブック B4 参照）
Write-Host "Note: バッチ自動実行はスケジュールタスク廃止（AI agent セキュリティ対応）により手動起動のみ"
Write-Host ""

# 6. 既存 CLAUDE.md 検出＋パッチ（F-A3a、別スクリプト）
Write-Host "Optional: Run detect-and-patch-claudemd.ps1 to patch existing CLAUDE.md files on this PC"
Write-Host ""

Write-Host "=== Setup complete ==="
Write-Host "Log added to: $VAULT\log.md (manual update recommended)"
exit 0
