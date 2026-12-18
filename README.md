# Lenovo Tab 3 8 Plus (`TB-8703`) — LineageOS 17.1 (Android 10) Bug Fixes & Optimizations

A collection of real-world bug fixes, battery/RAM/storage optimizations, and tested ADB scripts for **Lenovo Tab 3 8 Plus (`TB-8703N / X / R / F`, Snapdragon 625 `msm8953`)** running **LineageOS 17.1 (Android 10)**.

> Reference XDA thread for TB-8703 (Android 13 / LineageOS 20.0): [XDA Forums #4674665](https://xdaforums.com/t/rom-unofficial-treble-13-tb8703n-x-r-lineageos-20-0-for-lenovo-tab-3-8-plus.4674665/)

---

## Table of Contents
1. [Fix #1: Facebook / FB Lite / Instagram Video Freeze on Thumbnail](#fix-1-facebook--fb-lite--instagram-video-freeze-on-thumbnail)
2. [Optimization #1: Idle Battery Drain & Deep Sleep](#optimization-1-idle-battery-drain--deep-sleep)
3. [Optimization #2: Random Wi-Fi Disconnects on Dual-Band (Band Steering) Routers](#optimization-2-random-wi-fi-disconnects-on-dual-band-band-steering-routers)
4. [Optimization #3: Safe System Debloat (RAM & Background Services)](#optimization-3-safe-system-debloat-ram--background-services)
5. [Optimization #4: Storage Cleanup & ART App Compilation](#optimization-4-storage-cleanup--art-app-compilation)
6. [Quick Usage with ADB Scripts](#quick-usage-with-adb-scripts)
7. [Post-Fix Notes](#post-fix-notes)

---

## Fix #1: Facebook / FB Lite / Instagram Video Freeze on Thumbnail

### Symptoms
* Pressing Play on videos in **Facebook**, **Facebook Lite**, or **Instagram** causes the video to freeze permanently on the first frame / thumbnail.
* Other apps such as **YouTube** and **TikTok** still play videos normally.

### Root Cause
* Meta apps share the **HeroPlayer (ExoPlayer)** engine and call the system **MediaCodec** directly.
* On Android 10 (LineageOS 17.1), Android enables **Codec 2.0 (`c2.android.*`, including AV1)** alongside legacy **OMX** vendor blobs on `TB-8703`, causing the decoder to deadlock on the first frame.
* YouTube and TikTok bundle their own software decoders, so they are unaffected.

### Solution (100% Verified)

#### Step 1: Enable Rooted ADB Debugging on the Tablet
1. Go to **Settings → About tablet** → tap **Build number** 7 times.
2. Go to **System → Developer options** → enable:
   * **USB debugging**
   * **Rooted debugging**
3. Connect the tablet to your PC via USB and accept the *Allow USB debugging* prompt.

#### Step 2: Quick Temporary Test (Resets on Reboot)
Run the following commands in CMD / PowerShell / Terminal:
```bash
adb devices
adb root
adb shell setprop debug.stagefright.ccodec 0
adb shell "pkill -f media; am force-stop com.facebook.katana; am force-stop com.facebook.lite; am force-stop com.instagram.android"
```
Reopen Facebook / Instagram to verify video playback.

*(If another build still freezes with Codec 2.0 disabled, try lowering hardware OMX priority instead: `adb shell setprop debug.stagefright.ccodec 4` and `adb shell setprop debug.stagefright.omx_default_rank 1000`.)*

#### Step 3: Make It Permanent in `/system/build.prop`
```bash
adb root
adb remount
adb shell "grep -rn stagefright.ccodec /system/build.prop /vendor/build.prop 2>/dev/null"
```
If `grep` returns no existing entry, back up `build.prop` and append the property:
```bash
adb pull /system/build.prop build.prop.bak
adb shell "printf '\ndebug.stagefright.ccodec=0\n' >> /system/build.prop"
adb shell "tail -n 5 /system/build.prop"
adb reboot
```

#### Step 4: Verify After Reboot
```bash
adb shell getprop debug.stagefright.ccodec
```
Expected output: `0`.

---

## Optimization #1: Idle Battery Drain & Deep Sleep

On the LTE variant (`TB-8703X`), idle battery drain is commonly caused by:
1. **LTE modem continuously scanning for signal** when no SIM card is inserted (can stay active for 20+ hours).
2. **Wi-Fi background scanning & multicast wakeups** (`qcom_rx_wakelock`).
3. **Default Doze delay** (takes 30–60 minutes after screen-off before entering Deep Doze).
4. **MicroG Cloud Messaging (`mcs`)** keeping a persistent background connection (if using YouTube ReVanced / Morphe).

### Solution (Verified: ~98.6% Deep Sleep)

#### 1. Keep Wi-Fi Enabled in Airplane Mode (for Wi-Fi-only / No-SIM Usage)
Configure Airplane Mode so it disables the cellular modem without turning off Wi-Fi:
```bash
adb shell settings put global airplane_mode_radios "cell,bluetooth,nfc,wimax"
```
Then turn on **Airplane Mode** on the tablet and toggle **Wi-Fi** back on when needed.

#### 2. Disable Background Scanning & Tune Faster Deep Doze
Triggers Light Doze after 1 minute and Deep Doze after ~5–10 minutes of screen-off:
```bash
adb shell settings put global wifi_scan_always_enabled 0
adb shell settings put global ble_scan_always_enabled 0
adb shell settings put global wifi_wakeup_enabled 0
adb shell settings put global device_idle_constants "light_after_inactive_to=60000,light_pre_idle_to=60000,light_idle_to=180000,inactive_to=300000,sensing_to=0,locating_to=0,motion_inactive_to=0,idle_after_inactive_to=300000"
```
*(To restore default Doze timing: `adb shell settings delete global device_idle_constants`.)*

#### 3. Recommended On-Device Tweaks
* **Location:** Turn off **Location** (and Wi-Fi / Bluetooth scanning under Location settings) when unused.
* **MicroG (if installed):** Open **MicroG Settings** → turn off **Cloud Messaging** (prevents `mcs` / `SystemJobService` background wakeups; YouTube playback & login continue working normally).
* **Overnight standby:** Turn off Wi-Fi when leaving the tablet idle overnight to eliminate router multicast wakeups (`qcom_rx_wakelock`).

---

## Optimization #2: Random Wi-Fi Disconnects on Dual-Band (Band Steering) Routers

### Symptoms
* Wi-Fi randomly disconnects every few minutes (`DEAUTH_LEAVING` / `reason=15` / `ERROR_AUTH_FAILURE_TIMEOUT` / `ASSOCIATION_REJECTION`) even with strong signal bars, especially on ISP or mesh routers that merge **2.4GHz and 5GHz** under a single SSID (Auto Band Steering / 802.11v WNM).

### Root Cause
* When the router sends a band-steering / roaming frame (`WNM: Preferred List Available`) or Android scores 5GHz higher, the legacy `wcnss` Wi-Fi driver (kernel `3.18`) on `TB-8703` attempts to switch to 5GHz and gets stuck in the WPA 4-way handshake (`WPA: No SSID info found (msg 1 of 4)`), causing repeated disconnects (`reason=15`).
* Qualcomm's default Wi-Fi power-saving modes (`gEnableBmps=1`, `gEnableImps=1`) in `WCNSS_qcom_cfg.ini` can also drop handshake packets on older kernels.

### Solution A (Recommended — Permanent Driver Fix): Lock Wi-Fi to 2.4GHz & Disable BMPS/IMPS
Patch `/system/vendor/firmware/wlan/prima/WCNSS_qcom_cfg.ini` so the Wi-Fi chip only scans and connects on **2.4GHz** (`BandCapability=1`) and disables aggressive Wi-Fi sleep (`gEnableBmps=0`, `gEnableImps=0`). This stops 5GHz handoff failures across **all** Wi-Fi networks:

1. Back up the original config and remount `/vendor` as writable:
   ```bash
   adb root
   adb remount
   adb pull /system/vendor/firmware/wlan/prima/WCNSS_qcom_cfg.ini WCNSS_qcom_cfg.ini.bak
   ```
2. Update `BandCapability`, `gEnableBmps`, and `gEnableImps`:
   ```bash
   adb shell svc wifi disable
   adb shell "sed -i -e 's/^BandCapability=.*/BandCapability=1/' -e 's/^gEnableBmps=.*/gEnableBmps=0/' -e 's/^gEnableImps=.*/gEnableImps=0/' /system/vendor/firmware/wlan/prima/WCNSS_qcom_cfg.ini"
   adb shell svc wifi enable
   ```
3. Verify the active config and connection (`Frequency: 24xx MHz`):
   ```bash
   adb shell "grep -E '^(BandCapability|gEnableBmps|gEnableImps)=' /system/vendor/firmware/wlan/prima/WCNSS_qcom_cfg.ini"
   adb shell "dumpsys wifi | grep -m 1 'mWifiInfo SSID:'"
   ```
   *(To restore 5GHz later, push back `WCNSS_qcom_cfg.ini.bak` with `adb root && adb remount && adb push WCNSS_qcom_cfg.ini.bak /system/vendor/firmware/wlan/prima/WCNSS_qcom_cfg.ini`.)*

### Solution B (Per-Network Only, No `/vendor` Edit): Lock BSSID in `WifiConfigStore.xml`
If you only want to pin one specific saved network to its 2.4GHz BSSID while keeping 5GHz enabled for other locations (note: some routers using 802.11v WNM band steering may still override this at the driver layer — use Solution A if disconnects persist):

1. Find the **2.4GHz BSSID** (MAC address, `Frequency: 24xx MHz`) while connected:
   ```bash
   adb shell "dumpsys wifi | grep -m 1 'mWifiInfo SSID:'"
   ```
2. Disable Wi-Fi, back up `WifiConfigStore.xml`, and set the 2.4GHz BSSID (replace `<YOUR_2.4GHZ_BSSID>` with the actual MAC address, e.g. `aa:bb:cc:dd:ee:ff`):
   ```bash
   adb root
   adb shell svc wifi disable
   adb shell cp /data/misc/wifi/WifiConfigStore.xml /data/misc/wifi/WifiConfigStore.xml.bak
   adb shell "sed -i 's|<null name=\"BSSID\" />|<string name=\"BSSID\"><YOUR_2.4GHZ_BSSID></string>|' /data/misc/wifi/WifiConfigStore.xml"
   adb shell chown system:system /data/misc/wifi/WifiConfigStore.xml
   adb shell chmod 600 /data/misc/wifi/WifiConfigStore.xml
   adb shell restorecon /data/misc/wifi/WifiConfigStore.xml
   adb reboot
   ```
3. After reboot, turn Wi-Fi back on and verify the lock:
   ```bash
   adb shell "dumpsys wifi | grep -E 'mWifiInfo SSID:|ID: 0 SSID:' | head -n 5"
   ```
   *(To undo later or if you replace your router, simply **Forget** the Wi-Fi network on the tablet and reconnect.)*

---

## Optimization #3: Safe System Debloat (RAM & Background Services)

The `TB-8703` has 3 GB RAM (~2.85 GB usable). Disabling unused one-time setup, feedback, and unofficial-OTA packages frees background RAM and reduces wakeups while keeping core apps (Music/Eleven, AudioFX, Recorder, Camera, Play Store, etc.) untouched:

```bash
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
  adb shell pm disable-user --user 0 "$pkg"
done
```
All changes persist across reboots and are 100% reversible using:
```bash
adb shell pm enable <package_name>
```

---

## Optimization #4: Storage Cleanup & ART App Compilation

On the 16 GB model (~11 GB `/data`), trimming system caches and recompiling apps with `speed-profile` reclaims significant free space (often **1–2 GB** without touching logins or user data) and improves app launch speed and UI smoothness:

```bash
# Trim all app & system caches (safe, preserves logins & data)
adb shell pm trim-caches 999999999999

# Compile installed packages with ART speed-profile (run with battery > 20%, takes ~3-5 mins)
adb shell cmd package compile -m speed-profile -a
```

---

## Quick Usage with ADB Scripts

The [`scripts/`](./scripts/) folder contains ready-to-run ADB scripts (requires `adb` in `PATH`, with **USB debugging** enabled; **Rooted debugging** required for `build.prop` scripts):

| Script | OS | Purpose |
| --- | --- | --- |
| [`scripts/fix-meta-video-test.bat`](./scripts/fix-meta-video-test.bat) | Windows | Temporarily test `debug.stagefright.ccodec=0` (resets on reboot) |
| [`scripts/fix-meta-video-permanent.bat`](./scripts/fix-meta-video-permanent.bat) | Windows | Back up `build.prop`, permanently set `debug.stagefright.ccodec=0`, and reboot |
| [`scripts/restore-build-prop.bat`](./scripts/restore-build-prop.bat) | Windows | Restore `/system/build.prop` from `build.prop.bak` |
| [`scripts/fix-meta-video-permanent.sh`](./scripts/fix-meta-video-permanent.sh) | Linux / macOS | Back up `build.prop`, permanently set `debug.stagefright.ccodec=0`, and reboot |
| [`scripts/optimize-tb8703.bat`](./scripts/optimize-tb8703.bat) | Windows | Apply safe debloat, Airplane Mode Wi-Fi, Faster Deep Doze, cache trim & ART compile |
| [`scripts/optimize-tb8703.sh`](./scripts/optimize-tb8703.sh) | Linux / macOS | Apply safe debloat, Airplane Mode Wi-Fi, Faster Deep Doze, cache trim & ART compile |
| [`scripts/fix-wifi-24ghz.bat`](./scripts/fix-wifi-24ghz.bat) | Windows | Back up `WCNSS_qcom_cfg.ini`, lock Wi-Fi to 2.4GHz (`BandCapability=1`), and disable BMPS/IMPS |
| [`scripts/fix-wifi-24ghz.sh`](./scripts/fix-wifi-24ghz.sh) | Linux / macOS | Back up `WCNSS_qcom_cfg.ini`, lock Wi-Fi to 2.4GHz (`BandCapability=1`), and disable BMPS/IMPS |

---

## Post-Fix Notes
* After finishing, disable **Rooted debugging** in *Developer options* for better security.
* If you dirty-flash an updated Android 10 ROM later, `/system/build.prop` and `/system/vendor/firmware/wlan/prima/WCNSS_qcom_cfg.ini` will be overwritten — simply re-run the corresponding scripts.
* Settings applied via `pm disable-user` and `settings put global` persist across reboots until manually reverted or factory reset.
