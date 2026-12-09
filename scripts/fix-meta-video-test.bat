@echo off
chcp 65001 >nul
echo ============================================================
echo  TB-8703 LineageOS 17.1 - Test Fix Meta Video (Temporary)
echo ============================================================
echo.

adb devices
echo.
echo [1/3] Requesting ADB root...
adb root
if errorlevel 1 (
    echo [ERROR] Khong the chay adb root. Hay bat "Rooted debugging" trong Developer Options.
    pause
    exit /b 1
)

echo [2/3] Setting debug.stagefright.ccodec=0 (tam thoi)...
adb shell setprop debug.stagefright.ccodec 0

echo [3/3] Restarting media services & Meta apps...
adb shell "pkill -f media; am force-stop com.facebook.katana; am force-stop com.facebook.lite; am force-stop com.instagram.android"

echo.
echo [DONE] Hay mo Facebook / FB Lite / Instagram va test video!
echo (Luu y: Cau hinh tam thoi nay se mat sau khi khoi dong lai may.)
pause
