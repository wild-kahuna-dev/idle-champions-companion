@echo off
cd /d "%~dp0"
python Build-Overview.py --open %*
if errorlevel 1 pause
