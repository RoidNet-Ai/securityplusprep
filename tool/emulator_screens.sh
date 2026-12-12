#!/usr/bin/env bash
# Drives the installed app on a booted emulator and captures real screenshots.
# Every screen is grabbed from the running app, not a render harness.
set -euo pipefail

PKG=com.roidnet.securityplusprep
OUT=${OUT:-emulator-shots}
mkdir -p "$OUT"

shot() { adb exec-out screencap -p > "$OUT/$1.png"; echo "captured $1"; }

# Tap the centre of the first node whose text contains $1 (uiautomator dump).
tap_text() {
  local needle="$1" xml=/tmp/ui.xml
  adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1
  adb pull /sdcard/ui.xml "$xml" >/dev/null 2>&1
  python3 - "$needle" "$xml" <<'PY' > /tmp/tap.txt
import re,sys
needle,path=sys.argv[1],sys.argv[2]
xml=open(path,encoding='utf-8',errors='ignore').read()
for m in re.finditer(r'<node[^>]*>',xml):
    tag=m.group(0)
    t=re.search(r'text="([^"]*)"',tag)
    b=re.search(r'bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"',tag)
    if not t or not b: continue
    if needle.lower() in t.group(1).lower():
        x=(int(b.group(1))+int(b.group(3)))//2
        y=(int(b.group(2))+int(b.group(4)))//2
        print(x,y); break
PY
  read -r x y < /tmp/tap.txt || { echo "not found: $needle"; return 1; }
  adb shell input tap "$x" "$y"
  sleep 1.5
}

adb shell settings put global window_animation_scale 0 || true
adb shell settings put global transition_animation_scale 0 || true
adb shell settings put global animator_duration_scale 0 || true

adb shell am force-stop "$PKG" || true
adb shell am start -n "$PKG/.MainActivity" >/dev/null
sleep 6
shot 01_home

# Into the main working screen: the first domain row on the home table.
if tap_text "General Security"; then
  sleep 2
  shot 02_quiz
  # Answer the first option so the review card with source and report shows.
  if tap_text "NTFS"; then sleep 1; shot 03_answer; fi
  adb shell input keyevent KEYCODE_BACK; sleep 1.5
fi

# Settings, then the glossary from inside it.
adb shell am force-stop "$PKG"; sleep 1
adb shell am start -n "$PKG/.MainActivity" >/dev/null; sleep 4
if tap_text "Settings"; then sleep 1.5; shot 04_settings; fi

ls -l "$OUT"
