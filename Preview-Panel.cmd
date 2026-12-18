@echo off
powershell.exe -NoProfile -File "%~dp0Open-Mock.ps1" -View Companion
if errorlevel 1 pause
