#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""How many explanations say why the wrong options fail.

An exam question asks a candidate to reject three plausible options. An
explanation that justifies only the one it picked teaches half that skill, so
this measures the gap and holds the number so it can only fall on purpose.

The rule, deliberately strict, because a loose rule reports progress that is not
there (on the aws bank a word-overlap measure counted 917 items as covered when
the honest figure was 1,183):

    A wrong option counts as named only when the explanation contains that
    option's first three words as a contiguous phrase, or the whole option when
    it is shorter than three words. One shared word does not count.

Sequence and match items have no answer options to reject, so they are counted
separately and left out of the four columns: for them the rule that fixes the
order is what an explanation owes the reader.

    python3 tool/distractor_cover.py            # print the counts
    python3 tool/distractor_cover.py --check    # exit 1 if the bank got worse

The baseline in tool/distractor_baseline.txt is what --check compares against.
Raising a number there is a deliberate act that shows up in a diff, which is the
point: a new question without a distractor sentence pushes "none" up and fails
the check.
"""
import glob
import json
import re
import sys

BASELINE = 'tool/distractor_baseline.txt'


def norm(s):
    s = s.lower()
    s = re.sub(r'[^a-z0-9 ]+', ' ', s)
    return re.sub(r'\s+', ' ', s).strip()


def named(option, explanation_norm):
    words = norm(option).split()
    if not words:
        return False
    key = ' '.join(words[:3]) if len(words) >= 3 else ' '.join(words)
    return key in explanation_norm


def measure(path='assets/questions'):
    counts = {0: 0, 1: 0, 2: 0, 3: 0}
    singles = 0
    other = 0
    for f in sorted(glob.glob(path + '/*.json')):
        if f.endswith('manifest.json'):
            continue
        for q in json.load(open(f))['questions']:
            if not isinstance(q.get('choices'), list) or not isinstance(q.get('answer'), int):
                other += 1
                continue
            singles += 1
            exn = norm(q['explanation'])
            wrong = [c for i, c in enumerate(q['choices']) if i != q['answer']]
            counts[sum(1 for c in wrong if named(c, exn))] += 1
    return counts, singles, other


def baseline():
    out = {}
    for line in open(BASELINE, encoding='utf-8'):
        line = line.strip()
        if not line or line.startswith('#'):
            continue
        k, v = line.split('=')
        out[k.strip()] = int(v)
    return out


def main(argv):
    counts, singles, other = measure()
    print('single-answer items %d (sequence and match items not counted: %d)' % (singles, other))
    for k in (0, 1, 2, 3):
        print('names %d of 3 wrong options: %5d' % (k, counts[k]))
    if '--check' not in argv:
        return 0
    base = baseline()
    worse = []
    if counts[0] > base['none']:
        worse.append('none %d > %d' % (counts[0], base['none']))
    if counts[3] < base['three']:
        worse.append('three %d < %d' % (counts[3], base['three']))
    if singles != base['singles']:
        worse.append('singles %d != %d (update the baseline in the same commit)'
                     % (singles, base['singles']))
    if worse:
        print('distractor coverage got worse: ' + '; '.join(worse))
        return 1
    print('ok: no worse than the baseline')
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
