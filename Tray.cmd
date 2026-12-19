@echo off
if exist "%~dp0AgentPowerTools.exe" (
    start "" "%~dp0AgentPowerTools.exe"
    exit /b
)
start "" "%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -STA -WindowStyle Hidden -ExecutionPolicy Bypass -File "%~dp0Tray.ps1"
