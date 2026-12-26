#!/usr/bin/env bash
# Device proof that every ad format loads and draws: banner (above the
# bottom navigation bar), interstitial, app-open and rewarded.
#
# The emulator is a Google test device, so the app's real unit ids serve
# labelled test-mode creatives here. No test unit id is ever shipped.
# Fullscreen formats are shown through the debug-only flutter.debug_ad_test
# preference (main.dart reads it only under kDebugMode); the release APK
# the owner receives contains no such trigger.
set -uo pipefail
PKG=com.roidnet.securityplusprep
OUT=ads-shots
mkdir -p "$OUT"
FAIL=0

shot() { local f="$OUT/$1.png"; for i in 1 2; do adb exec-out screencap -p > "$f" 2>/dev/null; [ -s "$f" ] && break; sleep 2; done; [ -s "$f" ] || { echo "::error::screencap wrote nothing for $1 after two attempts; this lane's evidence would be missing that frame"; exit 1; }; echo "captured $1"; }
log_has() { adb logcat -d 2>/dev/null | grep -q "$1"; }
wait_log() { # pattern seconds label
  local pat="$1" secs="$2" label="$3" i
  for i in $(seq 1 "$secs"); do
    if log_has "$pat"; then echo "OK: $label"; return 0; fi
    sleep 2
  done
  echo "::error::missing log '$pat' ($label)"
  adb logcat -d 2>/dev/null | grep -i AdsInit | tail -20 || true
  FAIL=1; return 1
}

seed() { # ad_test_format_or_empty
  local fmt="$1" json esc extra xml b64
  json='{"onboarded":true,"disclaimerAccepted":true,"welcomeShown":true,"firstPaywallShown":true,"themeCode":"dark","localeCode":"en","dailyGoal":20}'
  esc=$(printf '%s' "$json" | sed 's/&/\&amp;/g; s/"/\&quot;/g')
  extra=""
  if [ -n "$fmt" ]; then
    extra=$(printf '  <string name="flutter.debug_ad_test">%s</string>\n' "$fmt")
  fi
  xml=$(printf '<?xml version="1.0" encoding="utf-8" standalone="yes" ?>\n<map>\n  <string name="flutter.progress_v1">%s</string>\n%s</map>\n' "$esc" "$extra")
  b64=$(printf '%s' "$xml" | base64 -w0)
  adb shell "run-as $PKG sh -c 'mkdir -p shared_prefs && echo $b64 | base64 -d > shared_prefs/FlutterSharedPreferences.xml'" || true
  adb shell am force-stop "$PKG" >/dev/null 2>&1 || true
}

launch() {
  adb logcat -c || true
  adb shell am start -S -W -n "$PKG/.MainActivity" >/dev/null 2>&1 || true
  sleep 6
}

close_ad() {
  # Test creatives put their close affordance top-right (and sometimes
  # top-left after a countdown); BACK also works for interstitial/app-open.
  for xy in "1010 90" "1030 70" "60 90" "1010 160"; do
    adb shell input tap $xy || true
    sleep 2
  done
  adb shell input keyevent KEYCODE_BACK || true
  sleep 2
}

adb shell settings put global hide_error_dialogs 1 || true
adb shell am force-stop com.google.android.apps.nexuslauncher || true
adb install -r build/app/outputs/flutter-apk/app-debug.apk

# ---- Banner: seeded home, banner must draw above the navigation bar ----
seed ""
launch
wait_log "AdsInit: ready" 75 "ads SDK ready" || true
wait_log "AdsInit: banner loaded" 90 "banner creative drawn" || true
# A cold-start app-open ad may legitimately be over the home screen by
# now; dismiss it so the banner frame shows the home layout itself.
if log_has "AdsInit: appopen shown"; then
  shot 00_appopen_cold_start
  close_ad
  wait_log "AdsInit: appopen dismissed" 30 "cold app-open dismissed" || true
fi
sleep 3
shot 01_home_banner_above_nav
adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1 || true
adb pull /sdcard/ui.xml "$OUT/ui_home.xml" >/dev/null 2>&1 || true
grep -oE 'text="(Home|Practice|Exam|Review|Settings)"[^>]*bounds="\[[0-9,]+\]\[[0-9,]+\]"' "$OUT/ui_home.xml" || true

# ---- Fullscreen formats, one seeded launch each ----
for fmt in interstitial appopen rewarded; do
  echo "== $fmt =="
  seed "$fmt"
  launch
  wait_log "AdsInit: ready" 75 "$fmt run SDK ready" || true
  wait_log "AdsInit: $fmt loaded" 120 "$fmt creative loaded" || true
  wait_log "AdsInit: $fmt shown" 60 "$fmt creative shown" || true
  sleep 3
  shot "02_${fmt}_shown"
  if [ "$fmt" = rewarded ]; then
    # A test rewarded video earns after it plays; give it time, then close.
    wait_log "AdsInit: rewarded earned" 45 "reward granted (+10 path)" || true
    shot 03_rewarded_after_video
  fi
  close_ad
  wait_log "AdsInit: $fmt dismissed" 30 "$fmt dismissed cleanly" || true
  shot "04_${fmt}_dismissed_home"
  PID=$(adb shell pidof "$PKG" 2>/dev/null | tr -d '\r' || true)
  echo "PID after $fmt: ${PID:-DEAD}"
  if [ -z "$PID" ]; then echo "::error::app died during $fmt"; FAIL=1; fi
done

adb logcat -d > "$OUT/logcat.txt" 2>&1 || true
grep -i AdsInit "$OUT/logcat.txt" | tail -30 || true
if grep -q 'FATAL EXCEPTION' "$OUT/logcat.txt"; then
  echo "::error::FATAL EXCEPTION during ads proof"; FAIL=1
fi
ls -la "$OUT"
if [ "$FAIL" -ne 0 ]; then echo "RESULT ADS-PROOF FAILED"; exit 1; fi
echo "RESULT ADS-PROOF PASS banner+interstitial+appopen+rewarded"
