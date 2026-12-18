@echo off
chcp 65001 >nul
echo ============================================================
echo  TB-8703 LineageOS 17.1 - Lock Wi-Fi to 2.4GHz & Disable BMPS/IMPS
echo  (Fixes random reason=15 disconnects on dual-band routers)
echo ============================================================
echo.

adb root
adb remount
if errorlevel 1 (
    echo [ERROR] adb remount failed. Enable Rooted debugging in Developer options.
    pause
    exit /b 1
)

set CFG=/system/vendor/firmware/wlan/prima/WCNSS_qcom_cfg.ini

echo [1/3] Backing up WCNSS_qcom_cfg.ini...
adb pull %CFG% "%~dp0WCNSS_qcom_cfg.ini.bak"

echo [2/3] Setting BandCapability=1, gEnableBmps=0, gEnableImps=0...
adb shell svc wifi disable
adb shell "sed -i -e 's/^BandCapability=.*/BandCapability=1/' -e 's/^gEnableBmps=.*/gEnableBmps=0/' -e 's/^gEnableImps=.*/gEnableImps=0/' %CFG%"
adb shell svc wifi enable

echo [3/3] Verifying updated settings...
adb shell "grep -E '^(BandCapability|gEnableBmps|gEnableImps)=' %CFG%"

echo.
echo [DONE] Wi-Fi is now locked to 2.4GHz!
pause
