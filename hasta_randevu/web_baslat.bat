@echo off
chcp 65001 >nul
echo === Akilli Randevu Sistemi (Web + Yapay Zeka) ===

powershell -NoProfile -Command "if (-not (Get-NetTCPConnection -LocalPort 5000 -State Listen -ErrorAction SilentlyContinue)) { exit 1 }"
if errorlevel 1 (
    echo [1/2] Yapay zeka sunucusu baslatiliyor (app.py)...
    start "Hastane Yapay Zeka API" cmd /k "cd /d C:\Users\hp\Desktop\hastane_yapay_zeka && python app.py"
    timeout /t 5 /nobreak >nul
) else (
    echo [1/2] Yapay zeka sunucusu zaten calisiyor (port 5000).
)

echo [2/2] Flutter Web Chrome'da aciliyor...
cd /d C:\Users\hp\Desktop\bitirme_projesi\hasta_randevu
flutter run -d chrome
