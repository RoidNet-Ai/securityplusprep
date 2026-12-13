#!/usr/bin/env bash
# Drives the installed app on a booted emulator and captures real screenshots.
# Every screen comes from the running app, not a render harness.
set -uo pipefail

PKG=com.roidnet.securityplusprep
OUT=${OUT:-emulator-shots}
mkdir -p "$OUT"

shot() {
  dismiss_system_dialogs
  adb exec-out screencap -p > "$OUT/$1.png"; echo "captured $1";
}

# Wait until our activity is the focused window (dismisses stray dialogs).
wait_focus() {
  for _ in $(seq 1 30); do
    if adb shell dumpsys window 2>/dev/null | grep -q "mCurrentFocus.*$PKG"; then
      return 0
    fi
    adb shell input keyevent KEYCODE_BACK >/dev/null 2>&1 || true
    sleep 1
  done
  echo "focus never reached; continuing"
}

# Seed onboarding so the run starts on the real home screen in a chosen locale.
seed_progress() {
  local locale="$1"
  local json
  json=$(printf '{"onboarded":true,"disclaimerAccepted":true,"welcomeShown":true,"firstPaywallShown":true,"themeCode":"dark","localeCode":"%s","dailyGoal":20}' "$locale")
  local esc
  esc=$(printf '%s' "$json" | sed 's/&/\\&amp;/g; s/"/\\&quot;/g')
  local xml
  xml=$(printf '<?xml version="1.0" encoding="utf-8" standalone="yes" ?>\n<map>\n  <string name="flutter.progress_v1">%s</string>\n</map>\n' "$esc")
  local b64
  b64=$(printf '%s' "$xml" | base64 -w0)
  adb shell "run-as $PKG sh -c 'mkdir -p shared_prefs && echo $b64 | base64 -d > shared_prefs/FlutterSharedPreferences.xml'" || true
  adb shell am force-stop "$PKG" >/dev/null 2>&1 || true
}

launch_route() {
  local locale="$1" theme="$2" route="$3"
  adb shell am start -S -W -n "$PKG/.MainActivity" --ez shot true \
    --es shot_locale "$locale" --es shot_theme "$theme" --es shot_route "$route" \
    >/dev/null 2>&1 || true
  sleep 9
  wait_focus
  sleep 3
}

launch() {
  local locale="${1:-en}"
  # -S stops any running copy first, so the extras are applied to a fresh start.
  adb shell am start -S -W -n "$PKG/.MainActivity" --ez shot true --es shot_locale "$locale" >/dev/null 2>&1 || true
  sleep 9
  wait_focus
  sleep 3
}

# Tap the centre of the first node whose text or content description contains $1.
# A system dialog (launcher ANR, "app isn't responding") steals every tap that
# follows it, so clear anything that is not our app before each step.
dismiss_system_dialogs() {
  for _ in 1 2 3; do
    top=$(adb shell dumpsys window 2>/dev/null | sed -n 's/.*mCurrentFocus=Window{[^ ]* [^ ]* \([^}]*\)}.*/\1/p' | head -1)
    case "$top" in
      *"$PKG"*) return 0 ;;
      *"Application Not Responding"*|*"isn't responding"*|*"is not responding"*)
        adb shell input keyevent KEYCODE_BACK >/dev/null 2>&1 || true
        sleep 2 ;;
      "") return 0 ;;
      *) adb shell am broadcast -a android.intent.action.CLOSE_SYSTEM_DIALOGS >/dev/null 2>&1 || true
         sleep 1 ;;
    esac
  done
}

# Bottom-nav taps by position: a label like "التدريب" also appears inside the
# home page ("مزيد من التدريب"), so text matching can hit a heading instead of
# the tab. The device is always 1080x2400 here.
NAV_Y=2090
nav_home_ltr() { adb shell input tap 113 $NAV_Y; sleep 3; }
nav_practice_ltr() { adb shell input tap 324 $NAV_Y; sleep 3; }
nav_exam_ltr() { adb shell input tap 538 $NAV_Y; sleep 3; }
nav_review_ltr() { adb shell input tap 751 $NAV_Y; sleep 3; }
nav_settings_ltr() { adb shell input tap 961 $NAV_Y; sleep 3; }
nav_home_rtl() { adb shell input tap 961 $NAV_Y; sleep 3; }
nav_practice_rtl() { adb shell input tap 751 $NAV_Y; sleep 3; }
nav_exam_rtl() { adb shell input tap 538 $NAV_Y; sleep 3; }
nav_review_rtl() { adb shell input tap 324 $NAV_Y; sleep 3; }
nav_settings_rtl() { adb shell input tap 113 $NAV_Y; sleep 3; }

# Is a string on screen right now? Used to confirm a tap really landed.
ui_has() {
  local needle="$1" xml=/tmp/ui_has.xml
  adb shell uiautomator dump /sdcard/ui_has.xml >/dev/null 2>&1
  adb pull /sdcard/ui_has.xml "$xml" >/dev/null 2>&1
  grep -q "$needle" "$xml"
}

tap_text() {
  local needle="$1" xml=/tmp/ui.xml
  adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1
  adb pull /sdcard/ui.xml "$xml" >/dev/null 2>&1
  python3 - "$needle" "$xml" <<'PY' > /tmp/tap.txt
import re,sys
needle,path=sys.argv[1],sys.argv[2]
try:
    xml=open(path,encoding='utf-8',errors='ignore').read()
except OSError:
    sys.exit(0)
for m in re.finditer(r'<node[^>]*>',xml):
    tag=m.group(0)
    labels=re.findall(r'(?:text|content-desc)="([^"]*)"',tag)
    b=re.search(r'bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"',tag)
    if not b: continue
    if any(needle.lower() in l.lower() for l in labels if l):
        x=(int(b.group(1))+int(b.group(3)))//2
        y=(int(b.group(2))+int(b.group(4)))//2
        print(x,y); break
PY
  local x y
  read -r x y < /tmp/tap.txt || true
  if [ -z "${x:-}" ]; then echo "not found: $needle"; return 1; fi
  adb shell input tap "$x" "$y"
  sleep 2
}

adb shell settings put global window_animation_scale 0 >/dev/null 2>&1 || true
adb shell settings put global transition_animation_scale 0 >/dev/null 2>&1 || true
adb shell settings put global animator_duration_scale 0 >/dev/null 2>&1 || true

# ---- English pass: home, a question, the review card, settings -------------
launch en
shot 01_home_en

# The big card's title is not tappable; its button is the way into a quiz.
if tap_text "Drill this domain"; then
  sleep 3
  shot 02_quiz_en
  if tap_text "A strong BIOS"; then sleep 1; shot 03_answer_en; fi
fi

adb shell am force-stop "$PKG" >/dev/null 2>&1 || true
launch en
if tap_text "Your stats"; then sleep 2; shot 21_stats_en; adb shell input keyevent KEYCODE_BACK >/dev/null 2>&1; sleep 2; fi
if tap_text "Search"; then sleep 2; shot 22_search_en; adb shell input keyevent KEYCODE_BACK >/dev/null 2>&1; sleep 2; fi
nav_practice_ltr; shot 23_practice_en
nav_exam_ltr; shot 24_exam_en
nav_review_ltr; shot 25_review_en
nav_home_ltr
if tap_text "Settings"; then shot 04_settings_en; fi
if tap_text "Acronym glossary"; then
  sleep 2
  adb shell input keyevent KEYCODE_BACK >/dev/null 2>&1 || true  # close the keyboard
  sleep 1
  shot 05_glossary_en
fi

# ---- Arabic pass: same screens in Arabic ----------------------------------
launch ar
shot 06_home_ar
if tap_text "تدرب على هذا المجال"; then sleep 3; shot 07_quiz_ar; fi

adb shell am force-stop "$PKG" >/dev/null 2>&1 || true
launch ar
if tap_text "الإعدادات"; then
  shot 08_settings_ar
  # Light theme: the status bar icons must stay readable on the light canvas.
  if tap_text "فاتح"; then
    sleep 2
    shot 09_settings_ar_light
    # The whole walk again on the light canvas: a table that reads well on dark
    # ground can collapse on cream, so every claimed screen is checked in both.
    if tap_text "قاموس الاختصارات"; then
      sleep 2
      adb shell input keyevent KEYCODE_BACK >/dev/null 2>&1 || true
      sleep 1
      shot 10_glossary_ar_light
    fi
    adb shell input keyevent KEYCODE_BACK >/dev/null 2>&1 || true
    sleep 2
    shot 11_home_ar_light
    tap_text "تدرب على هذا المجال" || true
    sleep 3
    if ! ui_has "تحقق"; then
      adb shell input keyevent KEYCODE_BACK >/dev/null 2>&1 || true
      sleep 1
      tap_text "تدرب على هذا المجال" || true
      sleep 3
    fi
    shot 12_quiz_ar_light
    if ! ui_has "تحقق"; then echo "WARN: quiz did not open for the light shot"; fi
    adb shell input keyevent KEYCODE_BACK >/dev/null 2>&1 || true
    sleep 2
    if tap_text "الإعدادات"; then sleep 2; shot 13_settings_ar_light; fi
    # Every other tab once on the light canvas: a table or a chart that reads
    # on dark ground can vanish on cream.
    nav_practice_rtl; shot 17_practice_ar_light
    nav_exam_rtl; shot 18_exam_ar_light
    nav_review_rtl; shot 19_review_ar_light
    nav_home_rtl
    if tap_text "إحصاءاتك"; then sleep 2; shot 20_stats_ar_light; adb shell input keyevent KEYCODE_BACK >/dev/null 2>&1; sleep 2; fi
  fi
fi

# ---- Purchase screen: the paywall a locked item opens ----------------------
# An emulator has no Play Store, so the plan cards here carry placeholder
# prices from a debug-only path. The layout, copy and tap targets are the real
# ones; the numbers are not.
launch_route en dark /paywall
shot 14_paywall_en
launch_route ar dark /paywall
shot 15_paywall_ar
launch_route ar light /paywall
shot 16_paywall_ar_light

echo "--- screens ---"
ls -l "$OUT"
