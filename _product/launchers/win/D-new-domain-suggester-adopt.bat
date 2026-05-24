@echo off
setlocal
rem === D-new-domain-suggester-adopt.bat - New domain Adopt mode launcher ===
rem Manual launcher (ASCII only to avoid CP932/UTF-8 encoding issues)
rem Target: _product\modules\atomic-to-systemic\scripts\new-domain-suggester.ps1 -Adopt
rem
rem Adopts only the proposal entries marked "採用: true" in
rem evolution/patterns/{YYYY-MM}_新ドメイン提案.md, appending to
rem _instance/.../systemic-domains.md and creating wiki/systemic/{newdomain}/_MOC.md.
rem
rem Prereq: Run D-new-domain-suggester.bat (proposal mode) first, then edit
rem the proposal file in Obsidian and flip the chosen candidates to true.

echo === D-new-domain-suggester (Adopt mode) manual run ===
echo Running: _product\modules\atomic-to-systemic\scripts\new-domain-suggester.ps1 -Adopt
echo.

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0..\_product\modules\atomic-to-systemic\scripts\new-domain-suggester.ps1" -Adopt %*
set RC=%ERRORLEVEL%

echo.
echo === Done (exit code: %RC%) ===
pause
