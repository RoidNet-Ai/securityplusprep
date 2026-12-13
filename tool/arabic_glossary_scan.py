#!/usr/bin/env python3
"""Scan the Arabic explanation bank against the agreed terminology.

Three checks, in order of how much they can be trusted.

1. Variants: items that use a listed wrong wording. This can only catch a
   mistake somebody already thought of, so it reads zero for as long as it is
   blind. It is kept because a listed wording is cheap to check.

2. Bound phrases: for a canonical that is a phrase whose head word never
   stands alone (جدار must be جدار الحماية), every occurrence of the head has
   to continue with the rest of the phrase. This needs no list of mistakes and
   cannot go out of date, so it is the check to extend.

3. Concept coverage: items whose English mentions the term but whose Arabic
   never uses the canonical. This is the inverted form of check 1 and covers
   every term, but it also flags honest paraphrases, so it reports rather than
   fails. Read the count and decide per item.

Usage: python3 tool/arabic_glossary_scan.py [bank.json]
The optional bank path lets a past version of the bank be measured with the
same rules, which is how the "how many would this have caught before" number
is produced.
"""
import json
import re
import sys

GLOSSARY = 'tool/arabic_glossary.json'
BANK = 'assets/questions/i18n/ar.json'
EN_DIR = 'assets/questions'


def _canonical_pattern(canonical):
    """The canonical wording as a pattern that tolerates the article.

    "بيانات اعتماد" is written "بيانات الاعتماد" whenever the phrase is
    definite, and a plain substring test misses every one of those. The first
    version of this check reported 52 credential items; 42 of them were the
    article, not the bank.
    """
    words = []
    for w in canonical.split():
        if w.startswith('ال') and len(w) > 3:
            w = w[2:]
        escaped = re.escape(w)
        # A feminine noun has a plural that does not contain the singular:
        # تجزئة is written تجزئات in the plural, ثغرة becomes ثغرات. Without
        # this the check calls a correct plural a missing term.
        if w.endswith('ة'):
            escaped = re.escape(w[:-1]) + '(?:ة|ات)'
        words.append('(?:ال)?' + escaped)
    return re.compile(r'\s+'.join(words))


def load_english():
    import glob
    out = {}
    for path in sorted(glob.glob(f'{EN_DIR}/d*.json')):
        for q in json.load(open(path, encoding='utf-8')).get('questions', []):
            out[q['id']] = q['explanation']
    return out


def main() -> int:
    bank_path = sys.argv[1] if len(sys.argv) > 1 else BANK
    glossary = json.load(open(GLOSSARY, encoding='utf-8'))
    bank = json.load(open(bank_path, encoding='utf-8'))
    english = load_english()

    print(f"{'term':26} {'canonical':20} {'items':>6} {'listed':>7} {'unbound':>8} {'coverage':>9}")
    listed_items = set()
    listed_soft = set()
    unbound = []
    coverage_gaps = {}
    for e in glossary['entries']:
        canon = e['canonical']
        items = sum(1 for v in bank.values() if canon in v)

        listed = set()
        for var in e['variants']:
            listed.update(k for k, v in bank.items() if var in v)
        if e.get('strict'):
            listed_items |= listed
        else:
            listed_soft |= listed

        # A head word that never stands alone must always be followed by the
        # rest of the phrase.
        bad_heads = []
        head = e.get('head')
        if head:
            then = e['then']
            then = then if isinstance(then, list) else [then]
            for k, v in bank.items():
                start = 0
                while True:
                    pos = v.find(head, start)
                    if pos < 0:
                        break
                    rest = v[pos + len(head):]
                    if not any(rest.startswith(t) for t in then):
                        snippet = v[max(0, pos - 12):pos + len(head) + 18]
                        bad_heads.append(f'{k}: …{snippet}…')
                    start = pos + len(head)
        unbound.extend(bad_heads)

        # Items whose English uses the term but whose Arabic never uses the
        # canonical wording.
        gaps = []
        pattern = e.get('match')
        if pattern:
            rx = re.compile(pattern, re.I)
            canon_rx = _canonical_pattern(canon)
            # Morphological variants of the same root (the verb of a noun, the
            # singular of a plural) are the same word, not a different one.
            also_rx = [re.compile(p) for p in e.get('also', [])]
            for k, v in bank.items():
                if k not in english or not rx.search(english[k]):
                    continue
                if canon_rx.search(v) or any(p.search(v) for p in also_rx):
                    continue
                gaps.append(k)
        coverage_gaps[e['en']] = gaps

        print(f"{e['en']:26} {canon:20} {items:6} {len(listed):7} {len(bad_heads):8} "
              f"{len(gaps):9}")

    print(f"\nitems using a listed wrong wording (strict, fails the build): "
          f"{len(listed_items)}")
    print(f"items using a listed wording on a term that is reported rather than "
          f"enforced: {len(listed_soft)}")
    for line in listed_items and sorted(listed_items)[:12]:
        pass
    if listed_items:
        print('  ' + ', '.join(sorted(listed_items)[:12]))

    print(f"items where a bound phrase broke: {len(unbound)}")
    for line in unbound[:12]:
        print(f'  {line}')

    total_gaps = sum(len(v) for v in coverage_gaps.values())
    print(f"items whose English names the term but whose Arabic never uses the "
          f"canonical: {total_gaps}")
    for term, gaps in sorted(coverage_gaps.items(), key=lambda kv: -len(kv[1])):
        if gaps:
            print(f'  {term}: {len(gaps)} -> {", ".join(gaps[:8])}')

    # Only the first two checks fail the build: the third needs a human read.
    failed = bool(listed_items or unbound)
    return 1 if failed else 0


if __name__ == '__main__':
    sys.exit(main())
