@echo off
setlocal
rem === switch-to-master.bat - このマシン (Win) をマスター環境に切替 ===
rem Target: _product\scripts\apply-master-mode.ps1
rem 配置: _onboarding\switch-to-master.bat (Vault root から見て 1 階層下)

echo === switch-to-master (Win) ===
echo This machine: %COMPUTERNAME%
echo.
echo This will:
echo   1. Update _instance\master.json to mark this machine as master
echo   2. Copy Win launchers (.bat) to actions\
echo   3. Install master version of operations-menu.ja.md
echo.
set /p CONFIRM="Continue? (Y/N): "
if /I not "%CONFIRM%"=="Y" (
    echo Cancelled.
    pause
    exit /b 0
)

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0..\_product\scripts\apply-master-mode.ps1"
set RC=%ERRORLEVEL%

echo.
echo === Done (exit code: %RC%) ===
pause
