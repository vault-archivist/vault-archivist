@echo off
setlocal
rem === 7-output.bat - Manage output/ lifecycle ===
rem Manual launcher (ASCII only to avoid CP932/UTF-8 encoding issues)
rem Target: _product\modules\output-mgmt\scripts\output-manage.ps1

echo === 7-output manual run ===
echo Running: _product\modules\output-mgmt\scripts\output-manage.ps1
echo.

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0..\_product\modules\output-mgmt\scripts\output-manage.ps1" %*
set RC=%ERRORLEVEL%

echo.
echo === Done (exit code: %RC%) ===
pause