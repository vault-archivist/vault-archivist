@echo off
REM setup-windows.bat — Windows 初回セットアップ + マスター/サブ選択
REM 実行: このファイルをダブルクリック
REM 配置: _onboarding\setup-windows.bat (Vault root から見て 1 階層下)

echo =========================================
echo Vault Archivist - Windows Setup
echo =========================================
echo This machine: %COMPUTERNAME%
echo.

REM Step 1: 基本セットアップ（ディレクトリ・hashes.txt・グローバル CLAUDE.md）
echo [1/2] Running base setup-new-device.ps1...
powershell -ExecutionPolicy Bypass -File "%~dp0..\_product\scripts\setup-new-device.ps1"
if %ERRORLEVEL% NEQ 0 (
    echo ERROR: setup-new-device.ps1 failed.
    pause
    exit /b 1
)
echo.

REM Step 2: マスター / サブ モード選択
echo [2/2] Master/Sub mode selection
echo.
echo This machine can be set up as:
echo   M = Master  (run batches here, primary device for ingest/review/etc.)
echo   S = Sub     (read-only viewing, no batch launchers)
echo   Q = Quit    (skip mode selection, configure later via switch-to-master.bat / switch-to-sub.bat)
echo.
set /p MODE="Choose M/S/Q: "

if /I "%MODE%"=="M" (
    echo.
    echo Applying MASTER mode...
    powershell -ExecutionPolicy Bypass -File "%~dp0..\_product\scripts\apply-master-mode.ps1"
) else if /I "%MODE%"=="S" (
    echo.
    echo Applying SUB mode...
    powershell -ExecutionPolicy Bypass -File "%~dp0..\_product\scripts\apply-sub-mode.ps1"
) else (
    echo Mode selection skipped. Run switch-to-master.bat or switch-to-sub.bat later.
)

echo.
echo =========================================
echo Next steps (manual):
echo 1. Install Obsidian: https://obsidian.md
echo 2. Install Claude Desktop: https://claude.ai/download
echo 3. Install Claude Code: npm install -g @anthropic-ai/claude-code
echo 4. Open this folder (%~dp0..) as Obsidian Vault
echo 5. In Obsidian: Install Remotely Save plugin, connect OneDrive
echo 6. Add 'actions/' to Remotely Save 'Regex of paths to ignore'
echo 7. (Optional) Claude Desktop MCP setup for Cowork/Chat — see _onboarding/ai-tools/new-user-setup.ja.md Step 3
echo.
echo See _onboarding/platform/windows-initial-setup.ja.md for full details.
echo =========================================
pause
