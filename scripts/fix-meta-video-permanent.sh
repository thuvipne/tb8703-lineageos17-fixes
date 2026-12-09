#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "=== TB-8703 LineageOS 17.1 - Fix Meta Video (Permanent) ==="
adb devices

echo "[1/5] Requesting ADB root & remount..."
adb root
adb remount

echo "[2/5] Checking existing stagefright.ccodec entries..."
EXISTING="$(adb shell "grep -rn stagefright.ccodec /system/build.prop /vendor/build.prop 2>/dev/null" || true)"
if [[ -n "${EXISTING}" ]]; then
    echo "[WARNING] Existing entry found:"
    echo "${EXISTING}"
    echo "Please inspect and edit manually to avoid duplicate/conflicting properties."
    exit 1
fi

echo "[3/5] Backing up /system/build.prop to ${SCRIPT_DIR}/build.prop.bak..."
adb pull /system/build.prop "${SCRIPT_DIR}/build.prop.bak"

echo "[4/5] Appending debug.stagefright.ccodec=0 to /system/build.prop..."
adb shell "printf '\ndebug.stagefright.ccodec=0\n' >> /system/build.prop"

echo "--- Last 5 lines of /system/build.prop ---"
adb shell "tail -n 5 /system/build.prop"
echo "------------------------------------------"

read -r -p "[5/5] Reboot tablet now? [y/N]: " ans
if [[ "${ans,,}" == "y" ]]; then
    adb reboot
fi
