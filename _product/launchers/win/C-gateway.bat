@echo off
setlocal
rem === C-gateway.bat - Gateway folder to inbox transfer ===
rem Manual launcher (ASCII only to avoid CP932/UTF-8 encoding issues)
rem Target: _product\modules\ingest\scripts\gateway-watch.ps1

echo === C-gateway manual run ===
echo Running: _product\modules\ingest\scripts\gateway-watch.ps1
echo.

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0..\_product\modules\ingest\scripts\gateway-watch.ps1" %*
set RC=%ERRORLEVEL%

echo.
echo === Done (exit code: %RC%) ===
pause