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
for i in 1 2; do adb exec-out screencap -p > "$OUT/01_cold_launch.png" 2>/dev/null; [ -s "$OUT/01_cold_launch.png" ] && break; sleep 2; done
[ -s "$OUT/01_cold_launch.png" ] || { echo "::error::screencap wrote nothing for 01_cold_launch.png after two attempts"; exit 1; }
adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1 || true
adb pull /sdcard/ui.xml "$OUT/ui.xml" >/dev/null 2>&1 || true
grep -oE 'text="[^"]+"' "$OUT/ui.xml" 2>/dev/null | head -40 || true
adb logcat -d > "$OUT/logcat.txt" 2>&1 || true
echo "== fatal / flutter errors =="
grep -nE 'FATAL EXCEPTION|AndroidRuntime|Process: com.roidnet|flutter.*(Exception|Error)|E/flutter|Unhandled|SIGSEGV|SIGABRT|tombstone|crash' "$OUT/logcat.txt" | head -80 || true
echo "== logcat tail (app) =="
grep -iE 'securityplusprep|flutter|AdsInit|RevenueCat|Purchases|google_mobile_ads|UMP|consent' "$OUT/logcat.txt" | tail -60 || true

# ---- Walk the real first-run path (only reached when alive) ----
tap_text() {
  local needle="$1"
  adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1 || true
  adb pull /sdcard/ui.xml "$OUT/ui.xml" >/dev/null 2>&1 || true
  python3 - "$needle" "$OUT/ui.xml" > /tmp/tap.txt <<'PYEOF'
import re,sys
needle,path=sys.argv[1],sys.argv[2]
try: xml=open(path,encoding='utf-8',errors='ignore').read()
except OSError: sys.exit(0)
for m in re.finditer(r'<node[^>]*>',xml):
    tag=m.group(0)
    labels=re.findall(r'(?:text|content-desc)="([^"]*)"',tag)
    b=re.search(r'bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"',tag)
    if b and any(needle.lower() in l.lower() for l in labels if l):
        print((int(b.group(1))+int(b.group(3)))//2,(int(b.group(2))+int(b.group(4)))//2); break
PYEOF
  local x y; read -r x y < /tmp/tap.txt || true
  if [ -z "${x:-}" ]; then echo "tap not found: $needle"; return 1; fi
  echo "tap $needle at $x $y"; adb shell input tap "$x" "$y"; sleep 3
}
shot() { local f="$OUT/$1.png"; for i in 1 2; do adb exec-out screencap -p > "$f" 2>/dev/null; [ -s "$f" ] && break; sleep 2; done; [ -s "$f" ] || { echo "::error::screencap wrote nothing for $1 after two attempts; this lane's evidence would be missing that frame"; exit 1; }; echo "captured $1"; }
if [ -n "$PID" ]; then
  shot 02_onboarding
  tap_text "Continue" || true; shot 03_onboarding2
  tap_text "Continue" || true
  tap_text "Continue" || true; shot 04_onboarding_goal
  tap_text "Build my plan" || true; shot 05_disclaimer
  tap_text "I understand" || true
  sleep 12; shot 06_after_disclaimer_paywall_or_home
  tap_text "Close" || true; sleep 2; shot 07_home
  if tap_text "Drill this domain"; then sleep 3; shot 08_free_quiz; fi
  adb shell input keyevent KEYCODE_BACK || true; sleep 2
  adb shell input tap 324 2220; sleep 3; shot 09_practice_locked
  adb shell input tap 961 2220; sleep 3; shot 10_settings
  PID=$(adb shell pidof "$PKG" 2>/dev/null | tr -d '\r' || true)
  echo "PID after walk: ${PID:-DEAD}"
  adb logcat -d > "$OUT/logcat.txt" 2>&1 || true
  echo "== fatal after walk =="
  grep -nE 'FATAL EXCEPTION|Process: com.roidnet' "$OUT/logcat.txt" | head -20 || true
fi

ls -la "$OUT"
if [ -z "$PID" ]; then echo "RESULT CRASH process-dead"; exit 2; fi
if grep -q 'FATAL EXCEPTION' "$OUT/logcat.txt"; then echo "RESULT CRASH fatal-exception"; exit 3; fi
echo "RESULT ALIVE pid=$PID"
