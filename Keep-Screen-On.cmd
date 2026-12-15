@echo off
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File "%~dp0Keep-Screen-On.ps1" -Prompt
if errorlevel 1 pause
