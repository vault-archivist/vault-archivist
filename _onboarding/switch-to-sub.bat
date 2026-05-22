@echo off
setlocal
rem === switch-to-sub.bat - このマシン (Win) をサブ環境に切替 ===
rem Target: _product\scripts\apply-sub-mode.ps1
rem 配置: _onboarding\switch-to-sub.bat (Vault root から見て 1 階層下)

echo === switch-to-sub (Win) ===
echo This machine: %COMPUTERNAME%
echo.
echo This will:
echo   1. Remove all launchers (.bat / .command) from actions\
echo   2. Install sub version of operations-menu.ja.md
echo   3. _instance\master.json is NOT changed
echo.
echo After this, batches cannot be launched from Obsidian on this machine.
echo.
set /p CONFIRM="Continue? (Y/N): "
if /I not "%CONFIRM%"=="Y" (
    echo Cancelled.
    pause
    exit /b 0
)

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0..\_product\scripts\apply-sub-mode.ps1"
set RC=%ERRORLEVEL%

echo.
echo === Done (exit code: %RC%) ===
pause
