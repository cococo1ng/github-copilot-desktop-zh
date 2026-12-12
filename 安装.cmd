@echo off
rem ASCII-only on purpose: cmd.exe reads this file in the OEM code page.
setlocal
cd /d "%~dp0"
where powershell.exe >nul 2>&1
if errorlevel 1 (
  echo PowerShell not found. Cannot continue.
  pause
  exit /b 1
)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0install.ps1" %*
set RC=%errorlevel%
echo.
if "%RC%"=="0" (
  echo Done. Use the desktop shortcut "GitHub Copilot 中文版" from now on.
) else (
  echo Installer exited with code %RC%. Read the message above.
)
pause
exit /b %RC%
