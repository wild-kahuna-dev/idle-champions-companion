@echo off
powershell.exe -NoProfile -File "%~dp0Open-Mock.ps1" -View Both %*
if errorlevel 1 pause
