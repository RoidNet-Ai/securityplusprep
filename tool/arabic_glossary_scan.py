#!/usr/bin/env python3
"""Scan the Arabic explanation bank against the agreed terminology.

Three checks, in order of how much they can be trusted.

1. Listed wordings: items that use a wrong wording somebody already wrote down.
   This can only catch the past, so it reads zero for as long as it is blind.
   Kept because a listed wording is cheap. Only strict entries fail the build.

2. Bound phrases: for a canonical whose head word never stands alone (جدار must
   be followed by حماية), every occurrence of every head has to continue with
   the rest of the phrase. Needs no list and cannot go out of date.

3. Concept coverage: items whose English names the term but whose Arabic never
   uses the agreed word. The inverted form of check 1, covering every term. It
   reports rather than fails, because it also flags honest paraphrase and the
   reader decides.

Two lessons are built into the matchers, both learned by being wrong:

- Arabic vowels are optional and break string matching (يستغل / يُستغل,
  تشفر / تشفّر), so both sides are compared without diacritics.
- A feminine noun's plural does not contain the singular (تجزئة / تجزئات,
  ثغرة / ثغرات), and the definite article sits inside a phrase
  (بيانات اعتماد / بيانات الاعتماد), so the canonical is matched as a pattern
  rather than a substring.

Usage: python3 tool/arabic_glossary_scan.py [bank.json]
The optional bank path measures a past version of the bank with the same rules.
"""
import glob
import json
import re
import sys

GLOSSARY = 'tool/arabic_glossary.json'
BANK = 'assets/questions/i18n/ar.json'
EN_DIR = 'assets/questions'

DIACRITICS = re.compile('[\u064B-\u0652\u0670]')


def strip_diacritics(text):
    return DIACRITICS.sub('', text)


def canonical_pattern(canonical):
    words = []
    for word in canonical.split():
        if word.startswith('ال') and len(word) > 3:
            word = word[2:]
        if word.endswith('ة'):
            # ة becomes ت when the word is in construct state: سلامة -> سلامتها
            escaped = re.escape(word[:-1]) + '(?:ة|ت|ات)'
        else:
            escaped = re.escape(word)
        words.append('(?:ال)?' + escaped)
    return re.compile(r'\s+'.join(words))


def load_english():
    out = {}
    for path in sorted(glob.glob(f'{EN_DIR}/d*.json')):
        for q in json.load(open(path, encoding='utf-8')).get('questions', []):
            out[q['id']] = q['explanation']
    return out


def main():
    bank_path = sys.argv[1] if len(sys.argv) > 1 else BANK
    glossary = json.load(open(GLOSSARY, encoding='utf-8'))
    bank = json.load(open(bank_path, encoding='utf-8'))
    english = load_english()
    plain = {k: strip_diacritics(v) for k, v in bank.items()}

    print(f"{'term':26} {'canonical':20} {'items':>6} {'listed':>7} {'unbound':>8} {'coverage':>9}")
    strict_hits = set()
    soft_hits = set()
    unbound = []
    gaps_by_term = {}

    for entry in glossary['entries']:
        canonical = entry['canonical']
        canon_rx = canonical_pattern(canonical)
        items = sum(1 for v in plain.values() if canon_rx.search(v))

        listed = set()
        for variant in entry['variants']:
            pattern = strip_diacritics(variant)
            listed.update(k for k, v in plain.items() if pattern in v)
        if entry.get('strict'):
            strict_hits |= listed
        else:
            soft_hits |= listed

        bad_heads = []
        heads = entry.get('heads') or ([entry['head']] if entry.get('head') else [])
        if heads:
            then = entry['then']
            then = then if isinstance(then, list) else [then]
            for head in heads:
                head = strip_diacritics(head)
                for key, value in plain.items():
                    start = 0
                    while True:
                        pos = value.find(head, start)
                        if pos < 0:
                            break
                        rest = value[pos + len(head):]
                        if not any(rest.startswith(strip_diacritics(t)) for t in then):
                            unbound.append(f'{key}: …{value[max(0, pos - 12):pos + len(head) + 18]}…')
                        start = pos + len(head)

        gaps = []
        match = entry.get('match')
        if match:
            rx = re.compile(match, re.I)
            also = [re.compile(strip_diacritics(p)) for p in entry.get('also', [])]
            for key, value in plain.items():
                if key not in english or not rx.search(english[key]):
                    continue
                if canon_rx.search(value) or any(p.search(value) for p in also):
                    continue
                gaps.append(key)
        gaps_by_term[entry['en']] = gaps

        print(f"{entry['en']:26} {canonical:20} {items:6} {len(listed):7} "
              f"{len(bad_heads):8} {len(gaps):9}")

    print(f"\nlisted wrong wording on a strict term (fails the build): {len(strict_hits)}")
    if strict_hits:
        print('  ' + ', '.join(sorted(strict_hits)[:12]))
    print(f"listed wording on a term that is reported rather than enforced: {len(soft_hits)}")
    print(f"bound phrase broken: {len(unbound)}")
    for line in unbound[:12]:
        print(f'  {line}')

    total = sum(len(v) for v in gaps_by_term.values())
    print(f"English names the term, Arabic never uses the agreed word: {total}")
    for term, gaps in sorted(gaps_by_term.items(), key=lambda kv: -len(kv[1])):
        if gaps:
            print(f'  {term}: {len(gaps)} -> {", ".join(gaps[:8])}')

    return 1 if (strict_hits or unbound) else 0


if __name__ == '__main__':
    sys.exit(main())
