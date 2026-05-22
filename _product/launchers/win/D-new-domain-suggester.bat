@echo off
setlocal
rem === D-new-domain-suggester.bat - New domain candidate suggester ===
rem Manual launcher (ASCII only to avoid CP932/UTF-8 encoding issues)
rem Target: _product\modules\atomic-to-systemic\scripts\new-domain-suggester.ps1

echo === D-new-domain-suggester manual run ===
echo Running: _product\modules\atomic-to-systemic\scripts\new-domain-suggester.ps1
echo.

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0..\_product\modules\atomic-to-systemic\scripts\new-domain-suggester.ps1" %*
set RC=%ERRORLEVEL%

echo.
echo === Done (exit code: %RC%) ===
pause