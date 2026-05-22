@echo off
setlocal
rem === 1-ingest.bat - full ingest pipeline (gateway -> ingest -> image-ocr) ===
rem Manual launcher (ASCII only to avoid CP932/UTF-8 encoding issues)
rem
rem Stage 1: _product\modules\ingest\scripts\gateway-watch.ps1
rem          (~/Obsidian-Inbox -> raw/inbox)
rem Stage 2: _product\modules\ingest\scripts\ingest-batch.ps1
rem          (raw/inbox -> wiki/atomic [text] / wiki/assets [images])
rem Stage 3: _product\modules\ingest\scripts\image-ocr.ps1
rem          (wiki/assets/{YYYY-MM}/ -> wiki/atomic/insights/ [OCR + description])
rem
rem Note: All three stages are invoked here so users only run one batch.
rem       For individual stage execution (verification), use C-gateway.bat /
rem       G-image-ocr.bat. ingest-batch can also be run from ps1 directly.

echo === 1-ingest manual run ===

echo --- Stage 1: gateway-watch (~/Obsidian-Inbox -^> raw/inbox) ---
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0..\_product\modules\ingest\scripts\gateway-watch.ps1"
set RC_GW=%ERRORLEVEL%
echo Stage 1 exit code: %RC_GW%
echo.

if not "%RC_GW%"=="0" (
    echo [WARN] gateway-watch exited with %RC_GW%. Continuing to ingest anyway.
    echo.
)

echo --- Stage 2: ingest-batch (raw/inbox -^> wiki/atomic, images -^> wiki/assets) ---
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0..\_product\modules\ingest\scripts\ingest-batch.ps1" %*
set RC_INGEST=%ERRORLEVEL%
echo Stage 2 exit code: %RC_INGEST%
echo.

if not "%RC_INGEST%"=="0" (
    echo [WARN] ingest-batch exited with %RC_INGEST%. Continuing to image-ocr anyway.
    echo.
)

echo --- Stage 3: image-ocr (wiki/assets -^> wiki/atomic/insights) ---
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0..\_product\modules\ingest\scripts\image-ocr.ps1"
set RC_OCR=%ERRORLEVEL%
echo Stage 3 exit code: %RC_OCR%

echo.
echo === Done (gateway: %RC_GW%, ingest: %RC_INGEST%, image-ocr: %RC_OCR%) ===
pause
