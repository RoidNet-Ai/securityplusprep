#!/usr/bin/env bash
# Fresh-install cold-launch check of a RELEASE apk on the booted emulator.
# Usage: crash_repro.sh <apk> <outdir> [locale]
set -uo pipefail
APK="$1"; OUT="${2:-crash-out}"; LOCALE="${3:-}"
PKG=com.roidnet.securityplusprep
mkdir -p "$OUT"
echo "== device =="; adb shell getprop ro.product.cpu.abi; adb shell getprop ro.build.version.sdk
if [ -n "$LOCALE" ]; then
  adb shell "cmd locale set-app-locales $PKG --locales $LOCALE" || true
  adb shell settings put system system_locales "$LOCALE" || true
fi
adb uninstall "$PKG" >/dev/null 2>&1 || true
echo "== install $APK =="
adb install -r "$APK" 2>&1 | tee "$OUT/install.txt"
adb shell dumpsys package "$PKG" | grep -E 'versionCode|versionName|primaryCpuAbi|firstInstallTime' | head -5 || true
adb logcat -c || true
echo "== cold launch =="
adb shell am start -S -W -n "$PKG/.MainActivity" 2>&1 | tee "$OUT/launch.txt" || true
sleep 20
PID=$(adb shell pidof "$PKG" 2>/dev/null | tr -d '\r' || true)
echo "PID after 20s: ${PID:-DEAD}"
adb shell dumpsys window 2>/dev/null | grep -E 'mCurrentFocus|mFocusedApp' | head -5 || true
adb exec-out screencap -p > "$OUT/01_cold_launch.png" || true
adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1 || true
adb pull /sdcard/ui.xml "$OUT/ui.xml" >/dev/null 2>&1 || true
grep -oE 'text="[^"]+"' "$OUT/ui.xml" 2>/dev/null | head -40 || true
adb logcat -d > "$OUT/logcat.txt" 2>&1 || true
echo "== fatal / flutter errors =="
grep -nE 'FATAL EXCEPTION|AndroidRuntime|Process: com.roidnet|flutter.*(Exception|Error)|E/flutter|Unhandled|SIGSEGV|SIGABRT|tombstone|crash' "$OUT/logcat.txt" | head -80 || true
echo "== logcat tail (app) =="
grep -iE 'securityplusprep|flutter|AdsInit|RevenueCat|Purchases|google_mobile_ads|UMP|consent' "$OUT/logcat.txt" | tail -60 || true
ls -la "$OUT"
if [ -z "$PID" ]; then echo "RESULT CRASH process-dead"; exit 2; fi
if grep -q 'FATAL EXCEPTION' "$OUT/logcat.txt"; then echo "RESULT CRASH fatal-exception"; exit 3; fi
echo "RESULT ALIVE pid=$PID"
