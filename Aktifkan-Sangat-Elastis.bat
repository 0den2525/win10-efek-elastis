@echo off
setlocal
title Efek sangat elastis - Windows 10
cd /d "%~dp0"

echo.
echo  Efek sangat elastis untuk Windows 10
echo  ------------------------------------------------
echo  Menyalakan animasi jendela, menu, tooltip, dan taskbar
echo  supaya gerakannya lebih empuk, mendekati nuansa Windows 11.
echo.
echo  Yang TIDAK dilakukan skrip ini:
echo    - tidak mengunduh apa pun
echo    - tidak mengubah file sistem
echo    - tidak butuh hak Administrator
echo.
echo  Cadangan pengaturan asli disimpan di:
echo    %LOCALAPPDATA%\Win10ElasticAnim\backup-original.json
echo  Untuk kembali seperti semula, jalankan Pulihkan-Pengaturan.bat
echo.
set /p GO=Lanjutkan? Ketik Y lalu Enter: 
if /I not "%GO%"=="Y" (
    echo Dibatalkan.
    exit /b 0
)

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Enable-Win10Elastic.ps1" -Profile SangatElastis
set "ERR=%ERRORLEVEL%"
echo.
if not "%ERR%"=="0" (
    echo Gagal. Tutup jendela ini lalu jalankan lagi, atau lihat pesan di atas.
) else (
    echo Selesai. Minimize sebuah jendela untuk merasakan animasinya.
)
echo.
pause
endlocal
