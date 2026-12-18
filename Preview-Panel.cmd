@echo off
start "" powershell.exe -NoProfile -WindowStyle Hidden -STA -File "%~dp0Preview.ps1" -View Panel
