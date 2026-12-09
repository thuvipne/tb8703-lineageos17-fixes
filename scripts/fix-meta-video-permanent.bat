@echo off
chcp 65001 >nul
echo ============================================================
echo  TB-8703 LineageOS 17.1 - Fix Meta Video (Permanent)
echo ============================================================
echo.

adb devices
echo.
echo [1/5] Requesting ADB root & remounting /system...
adb root
if errorlevel 1 (
    echo [ERROR] Khong the chay adb root. Hay bat "Rooted debugging" trong Developer Options.
    pause
    exit /b 1
)

adb remount
if errorlevel 1 (
    echo [ERROR] adb remount that bai. Khong the ghi truc tiep vao /system.
    pause
    exit /b 1
)

echo [2/5] Checking existing stagefright.ccodec entries...
for /f "delims=" %%i in ('adb shell "grep -rn stagefright.ccodec /system/build.prop /vendor/build.prop 2>/dev/null"') do (
    echo [WARNING] Da ton tai cau hinh: %%i
    echo Vui long kiem tra va sua thu cong de tranh trung lap/xung dot!
    pause
    exit /b 1
)

echo [3/5] Backing up /system/build.prop to build.prop.bak...
adb pull /system/build.prop "%~dp0build.prop.bak"
if errorlevel 1 (
    echo [ERROR] Khong the sao luu build.prop. Dung lai de dam bao an toan!
    pause
    exit /b 1
)

echo [4/5] Appending debug.stagefright.ccodec=0 to /system/build.prop...
adb shell "printf '\ndebug.stagefright.ccodec=0\n' >> /system/build.prop"
echo.
echo --- 5 dong cuoi cua /system/build.prop ---
adb shell "tail -n 5 /system/build.prop"
echo ------------------------------------------
echo.

set /p REBOOT_CHOICE="Ban co muon khoi dong lai may ngay bay gio? (y/n): "
if /i "%REBOOT_CHOICE%"=="y" (
    echo [5/5] Rebooting tablet...
    adb reboot
) else (
    echo [5/5] Da luu. Hay khoi dong lai may thu cong de ap dung.
)
pause
