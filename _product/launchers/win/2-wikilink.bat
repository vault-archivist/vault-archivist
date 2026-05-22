@echo off
setlocal
rem === 2-wikilink.bat - Build related: links between atomic notes ===
rem Manual launcher (ASCII only to avoid CP932/UTF-8 encoding issues)
rem Target: _product\modules\wikilink\scripts\wikilink-batch.ps1

echo === 2-wikilink manual run ===
echo Running: _product\modules\wikilink\scripts\wikilink-batch.ps1
echo.

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0..\_product\modules\wikilink\scripts\wikilink-batch.ps1" %*
set RC=%ERRORLEVEL%

echo.
echo === Done (exit code: %RC%) ===
pause