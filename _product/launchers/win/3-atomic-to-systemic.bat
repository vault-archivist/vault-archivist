@echo off
setlocal
rem === 3-atomic-to-systemic.bat - Suggest atomic to systemic chapter integration ===
rem Manual launcher (ASCII only to avoid CP932/UTF-8 encoding issues)
rem Target: _product\modules\atomic-to-systemic\scripts\atomic-to-systemic-batch.ps1

echo === 3-atomic-to-systemic manual run ===
echo Running: _product\modules\atomic-to-systemic\scripts\atomic-to-systemic-batch.ps1
echo.

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0..\_product\modules\atomic-to-systemic\scripts\atomic-to-systemic-batch.ps1" %*
set RC=%ERRORLEVEL%

echo.
echo === Done (exit code: %RC%) ===
pause