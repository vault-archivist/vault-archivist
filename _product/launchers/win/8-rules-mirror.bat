@echo off
setlocal
rem === 8-rules-mirror.bat - .claude/rules SSoT mirror push ===
rem Manual launcher (ASCII only to avoid CP932/UTF-8 encoding issues)
rem Target: _product\modules\rules-mirror\win\rules-mirror-push.ps1

echo === 8-rules-mirror manual run ===
echo Running: _product\modules\rules-mirror\win\rules-mirror-push.ps1
echo.

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0..\_product\modules\rules-mirror\win\rules-mirror-push.ps1" %*
set RC=%ERRORLEVEL%

echo.
echo === Done (exit code: %RC%) ===
pause