@echo off
setlocal
rem === G-image-ocr.bat - image OCR / Vision text extraction ===
rem Manual launcher (ASCII only to avoid CP932/UTF-8 encoding issues)
rem Target: _product\modules\ingest\scripts\image-ocr.ps1
rem
rem Scans wiki/assets/{YYYY-MM}/ for image files and uses Claude CLI Vision
rem (Read tool with image support) to extract OCR text + description + objects.
rem Output: wiki/atomic/insights/{YYYY-MM-DD}_image_{stem}.md
rem
rem Examples:
rem   G-image-ocr.bat                    - process all unprocessed images
rem   G-image-ocr.bat -WhatIf            - dry-run preview
rem   G-image-ocr.bat -Month 2026-04     - only wiki/assets/2026-04/
rem   G-image-ocr.bat -LimitFiles 3      - process at most 3 images
rem   G-image-ocr.bat -ForceReprocess    - re-process even if .md exists

echo === G-image-ocr manual run ===
echo Running: _product\modules\ingest\scripts\image-ocr.ps1
echo.

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0..\_product\modules\ingest\scripts\image-ocr.ps1" %*
set RC=%ERRORLEVEL%

echo.
echo === Done (exit code: %RC%) ===
pause
