@echo off
chcp 65001 >nul
echo ============================================================
echo  TB-8703 LineageOS 17.1 - Restore /system/build.prop
echo ============================================================
echo.

if not exist "%~dp0build.prop.bak" (
    echo [ERROR] Khong tim thay file sao luu "%~dp0build.prop.bak".
    pause
    exit /b 1
)

adb root
adb remount
if errorlevel 1 (
    echo [ERROR] adb remount that bai.
    pause
    exit /b 1
)

echo Restoring build.prop.bak to /system/build.prop...
adb push "%~dp0build.prop.bak" /system/build.prop
adb shell chmod 644 /system/build.prop

echo [DONE] Da khoi phuc! Khoi dong lai may...
adb reboot
pause
