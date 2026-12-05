@echo off
setlocal
set "SCRIPT_DIR=%~dp0"

net session >nul 2>&1
if %errorlevel%==0 (
    start "" powershell.exe -STA -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "%SCRIPT_DIR%src\App.ps1"
    exit /b 0
)

powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -Command "Start-Process -FilePath 'powershell.exe' -ArgumentList '-STA -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File \"%SCRIPT_DIR%src\App.ps1\"' -Verb RunAs"
