@echo off
setlocal
rem === A-periodic-review.bat - Periodic review aids generation ===
rem Manual launcher (ASCII only to avoid CP932/UTF-8 encoding issues)
rem Target: _product\modules\periodic-review\scripts\periodic-review.ps1

echo === A-periodic-review manual run ===
echo Running: _product\modules\periodic-review\scripts\periodic-review.ps1
echo.

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0..\_product\modules\periodic-review\scripts\periodic-review.ps1" %*
set RC=%ERRORLEVEL%

echo.
echo === Done (exit code: %RC%) ===
pause