#!/usr/bin/env bash
# Drives the installed app on a booted emulator and captures real screenshots.
# Every screen comes from the running app, not a render harness.
set -uo pipefail

PKG=com.roidnet.securityplusprep
OUT=${OUT:-emulator-shots}
mkdir -p "$OUT"

shot() {
  dismiss_system_dialogs
  # A screencap that never returns stalls every frame behind it; the run that
  # hit the 60 minute cap stopped exactly here.
  if timeout 40 adb exec-out screencap -p > "$OUT/$1.png"; then
    echo "captured $1"
  else
    echo "screencap failed for $1"; rm -f "$OUT/$1.png"
  fi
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
# An optional second argument adds the debug-only exam clock override, so a run
# can prove the countdown and the auto-submit without sitting the full paper.
# The app reads that key only under kDebugMode. It is one write on purpose:
# appending a second <map> block after the closing tag leaves the file
# unparseable, and Android then starts the app on default preferences with the
# onboarding flags gone.
seed_progress() {
  local locale="$1" clock_sec="${2:-}" theme="${3:-dark}"
  local json esc extra xml b64
  # The history is seeded from the app's own question bank (tool/seed_progress.py):
  # an emulator starts with nothing answered, and a store frame may not show an
  # empty stats screen.
  json=$(python3 tool/seed_progress.py "$locale" "$theme")
  esc=$(printf '%s' "$json" | sed 's/&/\&amp;/g; s/"/\&quot;/g')
  extra=""
  if [ -n "$clock_sec" ]; then
    extra=$(printf '  <int name="flutter.debug_exam_clock_sec" value="%s" />\n' "$clock_sec")
  fi
  xml=$(printf '<?xml version="1.0" encoding="utf-8" standalone="yes" ?>\n<map>\n  <string name="flutter.progress_v1">%s</string>\n%s</map>\n' "$esc" "$extra")
  b64=$(printf '%s' "$xml" | base64 -w0)
  adb shell "run-as $PKG sh -c 'mkdir -p shared_prefs && echo $b64 | base64 -d > shared_prefs/FlutterSharedPreferences.xml'" || true
  adb shell am force-stop "$PKG" >/dev/null 2>&1 || true
}

# Same seed, plus the debug-only exam clock override.
seed_progress_shortclock() {
  seed_progress "$1" "$2"
}

launch_with() {
  local locale="$1" theme="$2" route="${3:-}"
  adb shell am start -S -W -n "$PKG/.MainActivity" --ez shot true \
    --es shot_locale "$locale" --es shot_theme "$theme" \
    ${route:+--es shot_route "$route"} >/dev/null 2>&1 || true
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
# the tab. The coordinates below are the phone's (1080x2400) and are scaled to
# whatever the booted device reports, so the same walk runs on the tablet
# profile the iPad set needs instead of a second copy that drifts.
DEV_W=1080; DEV_H=2400
_wm=$(adb shell wm size 2>/dev/null | sed -n 's/.*: \([0-9]*\)x\([0-9]*\).*/\1 \2/p' | head -1)
if [ -n "${_wm:-}" ]; then set -- $_wm; DEV_W=$1; DEV_H=$2; fi
echo "device geometry ${DEV_W}x${DEV_H}"

# The tab bar is full width on a phone and centred on a tablet, so a fixed x
# hits the right tab on one and the wrong one on the other: the first tablet run
# tapped home five times and every frame came back the home screen. The tab is
# found by its label in the bottom band, with the old coordinates as a fallback.
nav_tap() { # fallback_x labels...
  local fx="$1"; shift
  local coords="" i
  # A dump that times out on a big tablet screen reads as "label not found",
  # which is how the tablet walk tapped the home tab for three screens in a row.
  for i in 1 2 3; do
    timeout 40 adb shell uiautomator dump /sdcard/nav.xml >/dev/null 2>&1
    timeout 20 adb pull /sdcard/nav.xml /tmp/nav.xml >/dev/null 2>&1
    coords=$(python3 tool/nav_tap.py /tmp/nav.xml "$DEV_H" "$@" 2>/dev/null || true)
    [ -n "$coords" ] && break
    sleep 2
  done
  if [ -n "$coords" ]; then adb shell input tap $coords; else adb shell input tap "$fx" $(( 2220 * DEV_H / 2400 )); fi
  sleep 3
}
nav_home_ltr() { nav_tap $(( 113 * DEV_W / 1080 )) "Home" "الرئيسية"; }
nav_practice_ltr() { nav_tap $(( 324 * DEV_W / 1080 )) "Practice" "التدريب"; }
nav_exam_ltr() { nav_tap $(( 538 * DEV_W / 1080 )) "Exam" "الاختبار"; }
nav_review_ltr() { nav_tap $(( 751 * DEV_W / 1080 )) "Review" "المراجعة"; }
nav_settings_ltr() { nav_tap $(( 961 * DEV_W / 1080 )) "Settings" "الإعدادات"; }
nav_home_rtl() { nav_tap $(( 961 * DEV_W / 1080 )) "الرئيسية" "Home"; }
nav_practice_rtl() { nav_tap $(( 751 * DEV_W / 1080 )) "التدريب" "Practice"; }
nav_exam_rtl() { nav_tap $(( 538 * DEV_W / 1080 )) "الاختبار" "Exam"; }
nav_review_rtl() { nav_tap $(( 324 * DEV_W / 1080 )) "المراجعة" "Review"; }
nav_settings_rtl() { nav_tap $(( 113 * DEV_W / 1080 )) "الإعدادات" "Settings"; }

# Navigate, then keep the frame only when the screen it should have opened is
# actually on display. A uiautomator dump can time out and read as a miss, so
# the tap is retried; a shot with no guard is how the tablet pass came back with
# three frames of the home screen.
shot_after_nav() { # nav function, a string only the destination carries, shot name
  local nav=$1 needle=$2 name=$3
  for _ in 1 2 3; do
    "$nav"; sleep 3
    if ui_has "$needle"; then shot "$name"; return 0; fi
  done
  echo "WARN: $name never reached its screen"
  return 1
}

# The tablet profile boots in landscape, where the app has no bottom bar to tap:
# every nav tap on it lands nowhere and three Arabic screens came back missing.
# The app takes a debug route at launch, so the same screen is opened that way
# and kept only when its own string is on display. The phone keeps the nav
# capture; this is the second way to the same screen, never a substitute one.
shot_via_route() { # route, a string only the destination carries, shot name
  local route=$1 needle=$2 name=$3 i
  for i in 1 2 3; do
    launch_with ar light "$route"
    if ui_has "$needle"; then shot "$name"; return 0; fi
  done
  echo "WARN: $name never reached its screen by route"
  return 1
}

# A system dialog that says the app is not responding blocks every dump under
# it, and the tablet answered-question step read as "no option found" thirteen
# times while the dialog sat on screen. Clear it and let the app run on.
clear_anr() {
  if ui_has "isn't responding"; then
    tap_text "Wait" >/dev/null 2>&1 || adb shell input keyevent KEYCODE_BACK >/dev/null 2>&1 || true
    sleep 3
  fi
}

# A question that has been answered and is showing its verdict, reached the way
# a person reaches it: open a missed question from the review list. Every step is
# confirmed and the whole route is retried, because a dump that times out reads
# as a miss, and a silent miss is how the eighth frame went missing twice.
ar_answer_shot() {
  # A question that has been answered. Reached the way a person reaches it:
  # open a missed question from the review list, choose an answer, submit. The
  # review list shows source lines of its own, so the screen is confirmed by the
  # report-a-problem row, which only the answered question carries.
  local try i
  for try in 1 2 3; do
    if ! ui_has "أبلغ عن مشكلة"; then
      clear_anr
      # The tablet's landscape rail has no tab to tap, and a blind tap there is
      # what left the app on "isn't responding": the wide layout opens the list
      # by route and skips the taps entirely.
      if [ "$DEV_W" -gt 1300 ]; then
        # The wide layout has no bottom bar to tap, so the review list is opened
        # by route and the row is opened by the words it carries: those rows put
        # their question stem in content-desc, not in text.
        #
        # The question that opens still needs an option tapped before «تحقق».
        # The phone does that with a fixed coordinate, which misses on this
        # layout, so three tablet runs tapped submit with nothing selected, the
        # verdict never appeared, and every guard read as a miss. The option is
        # found by its node here, the way the rest of the wide walk finds tiles.
        if [ "$try" = "1" ]; then
          launch_with ar light /review
          tap_first_option || tap_text "which" || true
          sleep 4
        else
          # The second way to the same screen: answer a question on the quiz
          # route. It is the app's answered question either way, and a route
          # that lands beats a list that keeps reading as a miss.
          launch_with ar light /quiz
          sleep 3
        fi
        tap_first_option || true
      else
        for i in 1 2 3; do
          nav_review_rtl; sleep 3
          ui_has "الأسئلة الخاطئة" && break
        done
        if ! ui_has "الأسئلة الخاطئة"; then launch_with ar light /review; fi
        if ! tap_first_option; then
          launch_with ar light /quiz
          tap_first_option || true
        fi
      fi
      sleep 4
      if ui_has "تحقق"; then
        [ "$DEV_W" -lt 1300 ] && adb shell input tap 540 740; sleep 2
        tap_text "تحقق" || true
        sleep 4
      fi
    fi
    if ui_has "أبلغ عن مشكلة"; then
      shot 36_quiz_ar_light_answered
      return 0
    fi
    sleep 2
  done
  echo "WARN: the Arabic answered question was not reached"
  return 1
}

# Is a string on screen right now? Used to confirm a tap really landed.
# A dump that times out leaves the last file in place, so a miss and a slow
# screen look the same; the file is removed first and the dump retried, and only
# a fresh hierarchy counts as an answer.
ui_has() {
  local needle="$1" xml=/tmp/ui_has.xml i
  for i in 1 2 3; do
    rm -f "$xml"
    timeout 45 adb shell uiautomator dump /sdcard/ui_has.xml >/dev/null 2>&1
    timeout 25 adb pull /sdcard/ui_has.xml "$xml" >/dev/null 2>&1
    if [ -s "$xml" ] && grep -q "<hierarchy" "$xml"; then
      grep -q "$needle" "$xml" && return 0
      return 1
    fi
    sleep 2
  done
  return 1
}

tap_text() {
  local needle="$1" xml=/tmp/ui.xml
  timeout 25 adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1
  timeout 20 adb pull /sdcard/ui.xml "$xml" >/dev/null 2>&1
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

tap_first_option() {
  # The answer tiles are the long, clickable text nodes under the question. A
  # fixed tap coordinate works on the English layout and misses on the Arabic
  # one, where the question wraps to more lines and the tiles sit lower.
  # A wide screen dumps slower than a phone one, and a dump that times out
  # reads as "no tile on this screen".
  timeout 45 adb shell uiautomator dump /sdcard/ui2.xml >/dev/null 2>&1
  timeout 25 adb pull /sdcard/ui2.xml /tmp/ui2.xml >/dev/null 2>&1
  local x y
  read -r x y < <(python3 "$(dirname "$0")/tap_first_option.py" /tmp/ui2.xml) || true
  if [ -z "${x:-}" ]; then
    # Keep the dump with the captures so a miss can be read instead of guessed.
    cp /tmp/ui2.xml "$OUT/ui2_failed_$(date +%s).xml" 2>/dev/null || true
    echo "no option found"; return 1
  fi
  adb shell input tap "$x" "$y"
  sleep 2
}

adb shell settings put global window_animation_scale 0 >/dev/null 2>&1 || true
adb shell settings put global transition_animation_scale 0 >/dev/null 2>&1 || true
adb shell settings put global animator_duration_scale 0 >/dev/null 2>&1 || true

# ---- Capturing --------------------------------------------------------------
# The lane has a 25 minute cap and the whole walk has to fit inside it. The
# frames that prove something go first and the pretty screens can be the part
# that gets cut: a step that can silently not happen, behind a limit nobody
# sees, is the same as a step that does not exist. The run on 121e951 was
# cancelled while capturing frame 26 and the clock frames were never taken.
# ---- Exam clock: the constant at t=0, then the wiring under a short clock ----
# These two frames are the load-bearing ones, so they run first: the lane has a
# 25 minute cap and a run that reached frame 26 never got here at all. Frame 1
# proves the clock starts at the configured limit; frame 2 proves the countdown
# decrements and the paper submits itself, using the debug-only prefs override so
# the run does not need ninety real minutes. Neither frame proves the
# full-length sit.
seed_progress en
launch_with en light /exam
if tap_text "Full-length mock"; then sleep 4; shot 30_fullmock_t0_en; fi

seed_progress_shortclock en 12
launch_with en light /exam
if tap_text "Full-length mock"; then sleep 22; shot 31_fullmock_autosubmit_en; fi

# Back to the plain seed the rest of the walk expects.
seed_progress en

# ---- English pass: home, a question, then one shot per tab ----------------
# Pushed routes (quiz, search, stats, glossary) have no bottom navigation, so
# the walk never depends on BACK: it relaunches the app to reach home again.
launch en
shot 01_home_en

if tap_text "Drill this domain"; then
  sleep 3
  shot 02_quiz_en
  if tap_text "A strong BIOS"; then sleep 1; shot 03_answer_en; fi
fi

launch_with en light
nav_practice_ltr; shot 23_practice_en
nav_exam_ltr; shot 24_exam_en
nav_review_ltr; shot 25_review_en
nav_home_ltr
if tap_text "Your stats"; then sleep 2; shot 21_stats_en; fi

# The search screen is a pushed route, so it is opened by name. Tapping "Search"
# from the home page hit the home page's own search field and photographed the
# home screen instead.
launch_with en light /search
# The field's hint is not exposed as a node on this screen, so the guard is the
# results button that appears once a query runs. This is the search frame: the
# results list, keyboard hidden.
adb shell input text "which"
sleep 4
# Hide the IME only while it is actually on screen: a BACK with no IME up pops
# the pushed route and loses the frame.
if adb shell dumpsys input_method 2>/dev/null | grep -q "mInputShown=true"; then
  adb shell input keyevent KEYCODE_BACK >/dev/null 2>&1 || true
  sleep 2
fi
# A focused field carries a blinking caret into the frame, which the review
# rejects. Opening one result and coming back leaves the query in place with the
# field unfocused.
if ui_has "Start practice"; then
  tap_first_option || true
  sleep 2
  adb shell input keyevent KEYCODE_BACK >/dev/null 2>&1 || true
  sleep 2
fi
if ui_has "Start practice"; then
  shot 22_search_en
  dump_ui 22
else
  # Second attempt: reach the same screen from home through the app bar icon.
  launch_with en light
  if tap_text "Search"; then
    sleep 2
    adb shell input text "which"
    sleep 4
    if adb shell dumpsys input_method 2>/dev/null | grep -q "mInputShown=true"; then
      adb shell input keyevent KEYCODE_BACK >/dev/null 2>&1 || true
      sleep 2
    fi
    if ui_has "Start practice"; then shot 22_search_en; fi
  fi
fi

launch_with en light
nav_settings_ltr; shot 04_settings_en
if tap_text "Acronym glossary"; then
  sleep 2
  adb shell input keyevent KEYCODE_BACK >/dev/null 2>&1 || true  # close the keyboard
  sleep 1
  shot 05_glossary_en
fi

# ---- English: the two screens the store frames still need ------------------
# Both are pushed routes, so each gets a fresh launch. The guard on every shot
# is a string that only that screen carries: a frame is only captured once the
# destination is on screen, never after a tap that silently did nothing.
launch_with en light
# The quick action sits under the domain list, so on a phone it is below the
# fold and a tap on its coordinates hits whatever is on screen instead.
adb shell input swipe 540 1800 540 800 300; sleep 2
adb shell input swipe 540 1800 540 800 300; sleep 2
if tap_text "Question of the day"; then
  sleep 3
  # The pushed route carries the button's own words as its app-bar title, so
  # this string proves the daily question opened and not the home screen.
  if ui_has "Question of the day"; then shot 34_daily_en; fi
fi

launch_with en light
if tap_text "Drill this domain"; then
  sleep 3
  # "Check" is the question screen's submit button and nothing else on the way
  # there carries it.
  if ui_has "Check"; then shot 35_quiz_light_en; fi
  # The options are the wide tiles in the lower half; the first one is at a
  # fixed row on this device (1080x2400). Tapping it and then Check puts the
  # verdict and the explanation on screen, which is what the frame claims.
  adb shell input tap 540 670; sleep 2
  if tap_text "Check"; then
    sleep 3
    if ui_has "SY0-801"; then shot 36_quiz_light_answered_en; fi
  fi
fi

# ---- Arabic pass: same screens in Arabic ----------------------------------
launch ar
shot 06_home_ar
if tap_text "تدرب على هذا المجال"; then sleep 3; shot 07_quiz_ar; fi

launch ar
nav_settings_rtl; shot 08_settings_ar

# ---- Light theme: every claimed screen once on the light canvas -----------
launch_with ar light
nav_settings_rtl; shot 09_settings_ar_light
if tap_text "قاموس الاختصارات"; then
  sleep 2
  adb shell input keyevent KEYCODE_BACK >/dev/null 2>&1 || true
  sleep 1
  shot 10_glossary_ar_light
fi

launch_with ar light
shot 11_home_ar_light
tap_text "تدرب على هذا المجال" || true
sleep 3
if ! ui_has "تحقق"; then
  tap_text "تدرب على هذا المجال" || true
  sleep 3
fi
shot 12_quiz_ar_light
if ! ui_has "تحقق"; then echo "WARN: quiz did not open for the light shot"; fi
# The answered state, the same one the English set uses on its second frame:
# tap the first option, submit, and keep the frame only if the verdict and the
# explanation are both there.
ar_answer_shot || true

launch_with ar light
shot_after_nav nav_practice_rtl "أوضاع سريعة" 17_practice_ar_light ||
  shot_via_route /practice "أوضاع سريعة" 17_practice_ar_light || true
shot_after_nav nav_exam_rtl "محاكي الاختبار" 18_exam_ar_light ||
  shot_via_route /exam "محاكي الاختبار" 18_exam_ar_light || true
shot_after_nav nav_review_rtl "الأسئلة الخاطئة" 19_review_ar_light ||
  shot_via_route /review "الأسئلة الخاطئة" 19_review_ar_light || true

# The answered question, reached the way a person reaches one: open a missed
# question from the review list, answer it, and keep the verdict. The tap on the
# option is the row the Arabic layout puts the first answer on.
ar_answer_shot || true
# The home screen again, after the answering above: its weakest-domain figure
# moves when a question is answered, so the frame that ships next to the stats
# screen has to be taken after that, not before it.
shot_after_nav nav_home_rtl "أضعف مجال" 15_home_ar_after || true
# The wide home has no "your statistics" card: on a tablet the same screen
# opens from the chart button in the home page's top corner, so that is where
# the tap goes there, and the frame is still kept only behind the screen's own
# title.
stats_tapped=0
if [ "$DEV_W" -gt 1300 ]; then
  # The wide home keeps its statistics behind an icon; the screen has its own
  # route, which is the same screen without a blind tap.
  launch_with ar light /stats && stats_tapped=1
else
  tap_text "إحصاءاتك" && stats_tapped=1
fi
if [ "$stats_tapped" = 1 ]; then
  sleep 3
  if ui_has "إحصاءاتك"; then shot 20_stats_ar_light; fi
fi

# The same search inside the Arabic screen. This is the frame that shows whether
# an English stem keeps its own direction when it is listed in an Arabic layout,
# and it is the one screen the direction fix could not be shown on before: the
# walk captured search in English only, and only the empty state.
if [ "${AR_SEARCH:-0}" = "1" ]; then
ar_search_shot() {
  adb shell input text "which"
  sleep 4
  if adb shell dumpsys input_method 2>/dev/null | grep -q "mInputShown=true"; then
    adb shell input keyevent KEYCODE_BACK >/dev/null 2>&1 || true
    sleep 2
  fi
  if ui_has "ابدأ التدريب"; then
    # Drop the caret the same way as the English capture: open a result, come
    # back, keep the query.
    tap_first_option || true
    sleep 2
    adb shell input keyevent KEYCODE_BACK >/dev/null 2>&1 || true
    sleep 2
  fi
  if ui_has "ابدأ التدريب"; then shot 33_search_results_ar_light; return 0; fi
  return 1
}
launch_with ar light /search
if ! ar_search_shot; then
  # The pushed route lands intermittently; the app-bar icon is the other way in.
  launch_with ar light
  if tap_text "بحث"; then sleep 2; ar_search_shot || true; fi
fi

fi

# The Arabic daily question: the English capture proved the route, so the same
# two swipes and the same guard run here. The button sits below the domain list.
launch_with ar light
adb shell input swipe 540 1800 540 800 300; sleep 2
adb shell input swipe 540 1800 540 800 300; sleep 2
if tap_text "سؤال اليوم"; then
  sleep 3
  if ui_has "سؤال اليوم"; then shot 34_daily_ar; fi
fi

# The full-length mock in Arabic: the same screen the English set takes, with
# its own countdown. The app-bar title is the guard.
seed_progress ar
launch_with ar light /exam
if tap_text "المحاكاة الكاملة"; then
  sleep 4
  if ui_has "المحاكاة الكاملة"; then shot 30_fullmock_t0_ar; fi
fi
seed_progress ar

launch_with ar light
nav_settings_rtl; shot 13_settings_ar_light

if [ "${SKIP_EXTRA:-0}" != "1" ]; then
# ---- Purchase screen: the paywall a locked item opens ----------------------
# An emulator has no Play Store, so the plan cards here carry placeholder
# prices from a debug-only path. The layout, copy and tap targets are the real
# ones; the numbers are not.
launch_with en dark /paywall
shot 14_paywall_en
launch_with ar dark /paywall
shot 15_paywall_ar
launch_with ar light /paywall
shot 16_paywall_ar_light

# ---- The content language notice ------------------------------------------
# Two frames per language: the welcome screen, which is the first screen a new
# user sees and only appears when onboarding is not complete, and a question
# with the notice above it. pm clear wipes the seeded progress so the welcome
# really is the first screen, not a re-render.
for loc in ar es; do
  adb shell pm clear "$PKG" >/dev/null 2>&1 || true
  launch_with "$loc" dark
  shot "26_welcome_${loc}"
done

# Spanish has never been walked before: home, then a question with the notice.
seed_progress es
launch_with es dark
shot 27_home_es
if tap_text "Practicar este dominio"; then sleep 3; shot 28_quiz_es; fi
fi



# The practice and review lists run past the bottom of the screen, and the
# tablet's own bottom bar slices whichever row is under it. Both are scrolled to
# their end, where the cut falls in empty space, and each frame is still kept
# only behind its screen's own title.
for pair in "practice|أوضاع سريعة|17b_practice_ar_light" \
            "review|الأسئلة الخاطئة|19b_review_ar_light"; do
  route=${pair%%|*}; rest=${pair#*|}; guard=${rest%%|*}; name=${rest#*|}
  launch_with ar light "/$route"
  wait_node "$guard" 45 || true
  for i in 1 2 3 4 5; do
    adb shell input swipe $(( DEV_W / 2 )) $(( 1200 * DEV_H / 1600 )) \
      $(( DEV_W / 2 )) $(( 400 * DEV_H / 1600 )) 250 >/dev/null 2>&1 || true
    sleep 1
  done
  if ui_has "$guard"; then shot "$name"; fi
  # At the end of the list the cut falls in the list's own bottom padding, so the
  # bottom edge is clean - but the last line of the row above is sliced by the
  # app bar (practice) or by the tabs (review), which the owner rejected on both
  # frames. Dragging the list up by a few pixels at a time hides that line behind
  # the bar and leaves the next row whole under it; the series is captured so the
  # stop that lands there is picked by looking, not guessed from one distance.
  for k in 0 1 2 3 4 5 6 7; do
    adb shell input swipe $(( DEV_W / 2 )) $(( 900 * DEV_H / 1600 )) \
      $(( DEV_W / 2 )) $(( 874 * DEV_H / 1600 )) 400 >/dev/null 2>&1 || true
    sleep 1
    if ui_has "$guard"; then shot "${name}_n${k}"; fi
  done
done

# The practice list's own end leaves the last line of the row above peeking
# under the app bar by a few pixels, and the list cannot scroll further: eight
# upward drags from its end return the same frame, and every stop below the end
# cuts a row at the bottom bar instead. The length of the list is what decides
# where its end falls, so a domain row is opened inline and the list is scrolled
# to its end again: a different length, a different stop. The capture is kept
# only while the practice screen is still the screen on display.
launch_with ar light /practice
wait_node "أوضاع سريعة" 45 || true
if tap_text "المفاهيم الأمنية العامة"; then
  sleep 3
  if ui_has "أوضاع سريعة" && ! ui_has "تحقق"; then
    for i in 1 2 3 4 5 6; do
      adb shell input swipe $(( DEV_W / 2 )) $(( 1200 * DEV_H / 1600 )) \
        $(( DEV_W / 2 )) $(( 400 * DEV_H / 1600 )) 250 >/dev/null 2>&1 || true
      sleep 1
    done
    if ui_has "أوضاع سريعة"; then shot 17d_practice_ar_light; fi
  fi
fi

echo "--- screens ---"
ls -l "$OUT"
