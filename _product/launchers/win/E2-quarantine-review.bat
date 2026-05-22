@echo off
setlocal
rem === E2-quarantine-review.bat - quarantine auto-review (BL-37) ===
rem Manual launcher (ASCII only to avoid CP932/UTF-8 encoding issues)
rem Target: _product\modules\quarantine-review\scripts\quarantine-review.ps1
rem
rem Scans raw/.quarantine/ and asks Claude to classify each file into
rem   re_ingest_recommended / confirmed_sensitive / user_review_required.
rem Re-ingest moves files back to raw/inbox/ with .skip-sensitivity-scan sidecar.
rem Sensitive files are archived under raw/.quarantine-archive/{YYYY-MM}/.
rem JSON sidecar is written to evolution/reviews/{YYYY-MM}/.quarantine-review-state.json
rem and periodic-review.ps1 merges it into summary.md / details.md.

echo === E2-quarantine-review manual run ===
echo Running: _product\modules\quarantine-review\scripts\quarantine-review.ps1
echo.

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0..\_product\modules\quarantine-review\scripts\quarantine-review.ps1" %*
set RC=%ERRORLEVEL%

echo.
echo === Done (exit code: %RC%) ===
pause
