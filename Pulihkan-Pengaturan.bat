@echo off
setlocal
title Pulihkan pengaturan animasi
cd /d "%~dp0"

echo.
echo  Mengembalikan animasi ke pengaturan sebelum skrip ini pertama kali dijalankan.
echo.
set /p GO=Pulihkan sekarang? Ketik Y lalu Enter: 
if /I not "%GO%"=="Y" (
    echo Dibatalkan.
    exit /b 0
)

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Enable-Win10Elastic.ps1" -Profile Pulihkan
echo.
pause
endlocal
