@echo off
setlocal
rem === E-auto-review.bat - needs_review auto-classification ===
rem Manual launcher (ASCII only to avoid CP932/UTF-8 encoding issues)
rem Target: _product\modules\periodic-review\scripts\auto-review-needs-review.ps1

echo === E-auto-review manual run ===
echo Running: _product\modules\periodic-review\scripts\auto-review-needs-review.ps1
echo.

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0..\_product\modules\periodic-review\scripts\auto-review-needs-review.ps1" %*
set RC=%ERRORLEVEL%

echo.
echo === Done (exit code: %RC%) ===
pause
