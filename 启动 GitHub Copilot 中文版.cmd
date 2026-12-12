@echo off
rem Keep this launcher ASCII-only: cmd.exe parses it in the OEM code page.
setlocal
set "ROOT=%~dp0"
set "COPILOT_ZH_CACHE_DIR=%ROOT%cache"
set "WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS=--remote-debugging-port=9222 --lang=zh-CN"
cd /d "%ROOT%"
if not exist "%ROOT%..\github.exe" exit /b 1
if exist "%ROOT%kill-old-injector.ps1" (
  powershell -NoProfile -ExecutionPolicy Bypass -File "%ROOT%kill-old-injector.ps1" >nul 2>&1
)
start "" /b "%ROOT%..\github.exe"
rem Rename the native window title (taskbar tooltip / Alt+Tab). The taskbar right-click
rem menu header is read from the exe's FileDescription, so it stays English by design.
if exist "%ROOT%zh-window-title.ps1" (
  start "" /b powershell -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File "%ROOT%zh-window-title.ps1" >nul 2>&1
)
if exist "%ProgramFiles%\nodejs\node.exe" (
  set "NODE_CMD=%ProgramFiles%\nodejs\node.exe"
) else (
  for /f "delims=" %%N in ('where node 2^>nul') do if not defined NODE_CMD set "NODE_CMD=%%N"
)
if not defined NODE_CMD exit /b 1
"%NODE_CMD%" "%ROOT%inject.js" >nul 2>&1
exit /b %errorlevel%
