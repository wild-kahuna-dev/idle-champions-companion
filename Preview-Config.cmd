@echo off
powershell.exe -NoProfile -File "%~dp0Open-Mock.ps1" -View Overview
if errorlevel 1 pause
