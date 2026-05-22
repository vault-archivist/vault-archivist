@echo off
setlocal
rem === 9-lint.bat - Vault lint check ===
rem Manual launcher (ASCII only to avoid CP932/UTF-8 encoding issues)

echo === 9-lint manual run ===
echo Running: _product\scripts\lint-check.ps1
echo.

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0..\_product\scripts\lint-check.ps1" %*
set RC=%ERRORLEVEL%

echo.
echo === Done (exit code: %RC%) ===
pause