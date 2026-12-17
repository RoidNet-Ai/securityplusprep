#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Two faults a bank can carry that no other gate here reads.

1. Stock filler. A wrong option with a stock phrase appended ("in every single
   case without any exception or tuning") is longer than it needs to be, so the
   length itself becomes a cue, and the phrase adds nothing a candidate can use.
   Seventeen options in securityplusprep carried exactly that string for
   months. The list below is anchored and deliberately short: "regardless of how
   much data leaves" is a real qualifier in a pricing option and must not trip
   it, while "at all times" and a bare trailing "always" are padding.

2. The key is the longest option. Measured on 2026-12-14: 40.1% of spp items
   and 28.5% of aws items, against a 25% chance. A candidate who always picks
   the longest option beats the exam without reading it, which is the
   difference between a bank that looks big and one worth paying for. The fix
   is to lengthen thin distractors into real mechanisms, never to truncate a
   key: a short key that is right is fine, a long key over stub distractors is
   the defect.

    python3 tool/option_shape_gate.py            # print the rates and faults
    python3 tool/option_shape_gate.py --check    # exit 1 if worse than baseline

Filler phrases are a hard fail with no baseline. The key-longest count is a
ratchet against tool/option_shape_baseline.txt so it can only fall, and the
rate for items listed in tool/new_items.txt is reported separately, because the
point of the ratchet is to see whether newly written items arrive with the old
shape or the new one.
"""
import glob
import json
import os
import re
import sys

BASELINE = 'tool/option_shape_baseline.txt'
NEW_ITEMS = 'tool/new_items.txt'

FILLER = [
    r'\bin every single case\b',
    r'\bwithout any exception\b',
    r'\bwithout exception\b',
    r'\bat all times\b',
    r'\bno matter what\b',
    r'\bunder all circumstances\b',
    r'\bin all (?:cases|situations)\b',
    r'\b100% of the time\b',
    r'\bfor absolutely every\b',
]
ABS_TAIL = r'[ ,;]\s*(?:always|never|only ever)\s*[.!]?$'
TARGET = 0.30 if 'securityplusprep' in os.getcwd() else 0.28


def items():
    out = []
    for f in sorted(glob.glob('assets/questions/*.json')):
        if f.endswith('manifest.json'):
            continue
        for q in json.load(open(f, encoding='utf-8'))['questions']:
            cs = q.get('choices') or []
            if isinstance(q.get('answer'), int) and len(cs) >= 2:
                out.append(q)
    return out


def new_ids():
    try:
        return {l.strip() for l in open(NEW_ITEMS, encoding='utf-8')
                if l.strip() and not l.startswith('#')}
    except FileNotFoundError:
        return set()


def measure():
    rows = items()
    new = new_ids()
    faults = []
    longest_all = longest_new = new_count = 0
    for q in rows:
        cs = q['choices']
        k = q['answer']
        for i, c in enumerate(cs):
            if i == k:
                continue
            low = c.lower()
            hit = next((p for p in FILLER if re.search(p, low)), None)
            if hit or re.search(ABS_TAIL, low):
                faults.append((q['id'], c, hit or 'trailing always/never'))
        others = [len(c) for i, c in enumerate(cs) if i != k]
        if len(cs[k]) > max(others):
            longest_all += 1
            if q['id'] in new:
                longest_new += 1
        if q['id'] in new:
            new_count += 1
    return rows, faults, longest_all, longest_new, new_count


def baseline():
    out = {}
    try:
        for line in open(BASELINE, encoding='utf-8'):
            line = line.strip()
            if not line or line.startswith('#'):
                continue
            k, v = line.split('=')
            out[k.strip()] = int(v)
    except FileNotFoundError:
        pass
    return out


def main(argv):
    # This gate reads assets/questions/*.json and tool/*.txt relative to the working directory.
    # Run from outside an app it found no rows and then divided by zero, so a reader saw a crash
    # where the truth was "nothing was judged" - on Dec 17 2026 it did that on all five banks it
    # was pointed at. Take the app as an argument, and exit 2 with UNJUDGED when there are no rows,
    # the same way gate_pin_check reports an unmeasurable check.
    args = [a for a in argv if not a.startswith('-')]
    if args:
        if not os.path.isdir(args[0]):
            print('UNJUDGED option_shape: %s is not a directory' % args[0])
            return 2
        os.chdir(args[0])
    rows, faults, longest_all, longest_new, new_count = measure()
    n = len(rows)
    if n == 0:
        print('UNJUDGED option_shape: no single-answer rows under %s/assets/questions, so nothing '
              'was judged' % os.getcwd())
        return 2
    print('single-answer items %d' % n)
    print('key is the longest option: %d (%.1f%%)  target <= %.0f%%'
          % (longest_all, 100 * longest_all / n, 100 * TARGET))
    if new_count:
        print('  of which newly written (%d in %s): %d (%.1f%%)'
              % (new_count, NEW_ITEMS, longest_new, 100 * longest_new / new_count))
    else:
        print('  no items listed in %s yet, so no new-item rate' % NEW_ITEMS)
    print('stock filler phrases: %d' % len(faults))
    for qid, text, why in faults[:20]:
        print('  %s: "%s"  (%s)' % (qid, text[:80], why))
    if '--check' not in argv:
        return 0
    base = baseline()
    worse = []
    if faults:
        worse.append('%d options carry stock filler' % len(faults))
    if 'keylongest' in base and longest_all > base['keylongest']:
        worse.append('key-longest %d > baseline %d' % (longest_all, base['keylongest']))
    if 'items' in base and n != base['items']:
        worse.append('items %d != baseline %d (update the baseline in the same commit)' % (n, base['items']))
    if worse:
        print('option shape got worse: ' + '; '.join(worse))
        return 1
    print('ok: no worse than the baseline')
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
