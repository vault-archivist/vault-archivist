@echo off
setlocal
rem === 3a-atomic-to-systemic-synthesize.bat - AI synthesize chapter bodies from assigned atomic notes ===
rem Manual launcher (ASCII only to avoid CP932/UTF-8 encoding issues)
rem Target: _product\modules\atomic-to-systemic\scripts\atomic-to-systemic-synthesize.ps1
rem
rem Prerequisite:
rem   Run 3-atomic-to-systemic first to generate wiki/systemic/{domain}/.proposals/_assignment.json

echo === 3a-atomic-to-systemic-synthesize manual run ===
echo Running: _product\modules\atomic-to-systemic\scripts\atomic-to-systemic-synthesize.ps1
echo.

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0..\_product\modules\atomic-to-systemic\scripts\atomic-to-systemic-synthesize.ps1" %*
set RC=%ERRORLEVEL%

echo.
echo === Done (exit code: %RC%) ===
pause
