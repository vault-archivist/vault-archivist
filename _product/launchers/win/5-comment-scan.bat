@echo off
setlocal
rem === 5-comment-scan.bat - Scan @claude:* comments in wiki ===
rem Manual launcher (ASCII only to avoid CP932/UTF-8 encoding issues)
rem Target: _product\modules\obsidian-comments\scripts\comment-scan.ps1

echo === 5-comment-scan manual run ===
echo Running: _product\modules\obsidian-comments\scripts\comment-scan.ps1
echo.

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0..\_product\modules\obsidian-comments\scripts\comment-scan.ps1" %*
set RC=%ERRORLEVEL%

echo.
echo === Done (exit code: %RC%) ===
pause