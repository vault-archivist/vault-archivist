@echo off
setlocal
rem === B-git-commit.bat - Git daily commit (manufacturer only) ===
rem Manual launcher (ASCII only)

echo === git-commit manual run ===
echo Running: _product\scripts\git-daily-commit.ps1
echo.

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0..\_product\scripts\git-daily-commit.ps1" %*
set RC=%ERRORLEVEL%

echo.
echo === Done (exit code: %RC%) ===
pause