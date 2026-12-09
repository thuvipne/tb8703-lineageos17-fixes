#!/usr/bin/env bash
set -euo pipefail

echo "============================================================"
echo " TB-8703 LineageOS 17.1 - Safe Optimization Script"
echo " (Debloat + Deep Doze + Airplane Wi-Fi + Cache + ART)"
echo "============================================================"
echo

adb devices

echo
echo "[1/4] Disabling unused system/Google packages..."
for pkg in \
  com.google.android.setupwizard \
  org.lineageos.setupwizard \
  com.google.android.partnersetup \
  com.google.android.onetimeinitializer \
  com.google.android.apps.restore \
  com.google.android.feedback \
  com.google.android.configupdater \
  org.lineageos.updater \
  com.android.stk; do
  adb shell pm disable-user --user 0 "$pkg" || true
done

echo
echo "[2/4] Configuring Deep Doze, background scanning, and Airplane Mode (keep Wi-Fi)..."
adb shell settings put global wifi_scan_always_enabled 0
adb shell settings put global ble_scan_always_enabled 0
adb shell settings put global wifi_wakeup_enabled 0
adb shell settings put global airplane_mode_radios "cell,bluetooth,nfc,wimax"
adb shell settings put global device_idle_constants "light_after_inactive_to=60000,light_pre_idle_to=60000,light_idle_to=180000,inactive_to=300000,sensing_to=0,locating_to=0,motion_inactive_to=0,idle_after_inactive_to=300000"

echo
echo "[3/4] Trimming system and app caches..."
adb shell pm trim-caches 999999999999

echo
echo "[4/4] Compiling apps with ART speed-profile (may take 3-5 minutes)..."
adb shell cmd package compile -m speed-profile -a || true

echo
echo "[DONE] Optimization complete!"
