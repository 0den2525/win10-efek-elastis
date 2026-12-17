@echo off
title Menu efek elastis - Windows 10
cd /d "%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Enable-Win10Elastic.ps1"
echo.
pause
