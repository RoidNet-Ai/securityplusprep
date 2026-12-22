#!/usr/bin/env python3
"""Point the frame generator at the device walk's captures.

The eight frames are built from screens of the running app, not from the
widget renders in test/screenshots. The difference is not cosmetic: a golden
run has no system fonts, so the Arabic meaning line on the glossary screen
draws as a row of boxes there and as Arabic on a phone. A frame made from a
golden would ship the boxes.

tool/emulator_screens.sh names its shots after the walk step, the generator
asks for them by screen, so this copies one into the other:

    python3 store/import_device_shots.py --from emulator-shots --to test/screenshots/en

A screen with no capture is an error, and a capture is never used for two
frames: the point of the set is eight different screens.
"""
import argparse
import os
import shutil
import sys

# screen the frame needs -> walk shots that can supply it, best first
EN = [
    ("04_exam.png", ["24_exam_en.png"]),
    # The answered question is the "every answer explained" frame: without the
    # verdict and the explanation the screen does not carry that claim.
    ("02_quiz.png", ["36_quiz_light_answered_en.png", "03_answer_en.png"]),
    ("05_stats.png", ["21_stats_en.png"]),
    ("11_daily.png", ["34_daily_en.png"]),
    ("09_search.png", ["32_search_results_en.png", "22_search_en.png"]),
    ("13_mock.png", ["30_fullmock_t0_en.png"]),
    # The glossary screen focuses its search field on open and the frame shows
    # a blinking caret over an empty field; the review screen carries the same
    # claim with a populated list.
    ("10_review.png", ["25_review_en.png"]),
    ("07_dark_quiz.png", ["02_quiz_en.png"]),
]

# The Arabic walk captures the same eight screens with RTL layouts. Its answered
# question and its search results are the two the walk only learned to reach
# later, so they keep their own candidates here.
AR = [
    ("04_exam.png", ["18_exam_ar_light.png"]),
    ("02_quiz.png", ["36_quiz_ar_light_answered.png"]),
    ("05_stats.png", ["20_stats_ar_light.png"]),
    ("11_daily.png", ["34_daily_ar.png"]),
    ("09_search.png", ["33_search_results_ar_light.png"]),
    ("13_mock.png", ["30_fullmock_t0_ar.png"]),
    ("10_review.png", ["19_review_ar_light.png"]),
    ("07_dark_quiz.png", ["07_quiz_ar.png"]),
    # The Arabic set's fifth frame: the search screen is out of it (the field
    # keeps focus and the caret shows), so the practice list takes the slot.
    ("06_practice.png", ["17_practice_ar_light.png"]),
]

# The iPad set: ten frames at tablet size, Arabic. The composer asks for these
# ten names. The search slot falls back to the review list when the search frame
# is not clean: the results list keeps the field focused and the frame carries a
# caret, which the review rejects.
TABLET = [
    ("01_home.png", ["15_home_ar_after.png", "11_home_ar_light.png"]),
    ("02_quiz.png", ["36_quiz_ar_light_answered.png"]),
    ("04_exam.png", ["18_exam_ar_light.png"]),
    ("05_stats.png", ["20_stats_ar_light.png"]),
    ("06_practice.png", ["17_practice_ar_light.png"]),
    ("13_mock.png", ["30_fullmock_t0_ar.png"]),
    ("11_daily.png", ["34_daily_ar.png"]),
    ("10_review.png", ["19_review_ar_light.png"]),
    ("08_dark_home.png", ["06_home_ar.png"]),
    ("07_dark_quiz.png", ["07_quiz_ar.png"]),
]

WALKS = {"en": EN, "ar": AR, "tablet": TABLET}

# A screen the set no longer draws a frame from. The walk still tries it (the
# search creative asset uses it when it lands), but a pass that does not reach
# it must not block the eight frames that do not need it.
OPTIONAL = {"en": set(), "ar": {"09_search.png"}, "tablet": set()}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--from", dest="src", required=True, help="directory of emulator captures")
    ap.add_argument("--to", dest="dst", required=True, help="screenshot dir the generator reads")
    ap.add_argument("--lang", default="en", choices=sorted(WALKS))
    ap.add_argument("--check-only", action="store_true")
    args = ap.parse_args()

    plan = WALKS[args.lang]
    optional = OPTIONAL[args.lang]
    chosen, missing = {}, []
    for screen, candidates in plan:
        for cand in candidates:
            path = os.path.join(args.src, cand)
            if os.path.exists(path):
                chosen[screen] = cand
                break
        else:
            if screen not in optional:
                missing.append((screen, candidates))

    for screen, cand in chosen.items():
        print(f"{screen:18s} <- {cand}")
    # A screen this pass did not reach keeps no file in the destination: a
    # stale capture from an earlier pass is how the tablet set came back with
    # three frames of the home screen. The set is copied as far as it goes and
    # the run still ends non-zero, so a short set is loud and never silent.
    for screen, candidates in missing:
        print(f"MISSING {screen}: none of {', '.join(candidates)}", file=sys.stderr)
        stale = os.path.join(args.dst, screen)
        if os.path.exists(stale):
            os.remove(stale)
            print(f"removed stale {stale}", file=sys.stderr)

    used = [c for c in chosen.values()]
    if len(set(used)) != len(used):
        sys.exit("a capture was used for two frames")

    for screen in sorted(optional - set(chosen)):
        print(f"optional {screen}: no capture this pass")
    if args.check_only:
        return
    os.makedirs(args.dst, exist_ok=True)
    for screen, cand in chosen.items():
        shutil.copyfile(os.path.join(args.src, cand), os.path.join(args.dst, screen))
        print("copied", os.path.join(args.dst, screen))
    if missing:
        sys.exit(f"{len(missing)} screen(s) have no capture; the rest were copied")


if __name__ == "__main__":
    main()
