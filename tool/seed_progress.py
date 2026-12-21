import json
import glob
import sys

locale = sys.argv[1]
theme = sys.argv[2] if len(sys.argv) > 2 else "dark"

# A store frame may not show an empty stats screen, and the emulator starts with
# no history at all. Seed the answers a real user would have: the first twelve
# questions of each domain, answered with a plausible mix, plus one finished
# mock. Ids come from the app's own bank, so the tallies land in the right
# categories instead of on invented ids.
attempts, correct, missed = {}, {}, {}
for fi, path in enumerate(sorted(glob.glob("assets/questions/*.json"))):
    data = json.load(open(path, encoding="utf-8"))
    qs = data.get("questions") or []
    for i, q in enumerate(qs[:12]):
        qid = q.get("id")
        if not qid:
            continue
        attempts[qid] = 1
        # ~72% right, deterministic: three of every eleven are missed.
        # The miss pattern is shifted per domain, so the five categories do not
        # all land on the same percentage: a stats frame with 75% five times
        # reads as staged even though every figure matches the app.
        if (i + fi * 3) % 11 not in (2, 5, 9):
            correct[qid] = 1
        else:
            # A wrong answer puts the question in the missed queue, which is
            # what the review screen lists. Without it that screen photographs
            # as "No missed questions", which is an empty state, not a frame.
            missed[qid] = 0

progress = {
    "onboarded": True,
    "disclaimerAccepted": True,
    "welcomeShown": True,
    "firstPaywallShown": True,
    "themeCode": theme,
    "localeCode": locale,
    "dailyGoal": 20,
    "attempts": attempts,
    "correct": correct,
    "bookmarks": [],
    "missedStreak": missed,
    "exams": [
        {"categoryId": "all", "correct": 75, "total": 90, "passed": True,
         "secondsUsed": 3600, "dateIso": "2026-12-18T10:00:00Z"}
    ],
    "endorsements": [],
}
print(json.dumps(progress, ensure_ascii=False, separators=(",", ":")))
