@echo off
setlocal
rem === F-tags-backfill.bat - retroactive tag generation for existing notes ===
rem Manual launcher (ASCII only to avoid CP932/UTF-8 encoding issues)
rem Target: _product\modules\ingest\scripts\tags-backfill.ps1
rem
rem Scans wiki/atomic/{analysis,decisions,insights}/ for notes with missing/empty tags
rem and uses Claude CLI to generate 3-5 kebab-case tags retroactively.
rem
rem Examples:
rem   F-tags-backfill.bat                     - process all candidates
rem   F-tags-backfill.bat -WhatIf             - dry-run preview
rem   F-tags-backfill.bat -LimitFiles 5       - process at most 5 notes
rem   F-tags-backfill.bat -Class insights     - only insights/ class

echo === F-tags-backfill manual run ===
echo Running: _product\modules\ingest\scripts\tags-backfill.ps1
echo.

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0..\_product\modules\ingest\scripts\tags-backfill.ps1" %*
set RC=%ERRORLEVEL%

echo.
echo === Done (exit code: %RC%) ===
pause
