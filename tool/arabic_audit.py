#!/usr/bin/env python3
"""Audit the Arabic explanation bank for machine-made leftovers.

Reports, per finding class, the item ids so they can be fixed by hand:
  latin      Latin letters inside an Arabic sentence (untranslated term or leftover English)
  placeholder TODO/TBD/XXX/??/{} markers
  noend      sentence that does not end with . ! ? or the Arabic question mark
  repeat     the same sentence twice in one entry
  short      suspiciously short for an explanation
  dblspace   doubled space or space before punctuation
  dupword    the same word twice in a row
"""
import json, re, sys, collections

AR = re.compile(r'[\u0600-\u06FF]')
LATIN = re.compile(r'[A-Za-z]')
END = re.compile(r'[.!?\u061F]$')

# Terms that are correct as Latin inside Arabic: product and protocol names that
# Arabic security writing keeps in Latin script.
ALLOWED = {w for ln in open('tool/arabic_terms.txt')
           if not ln.lstrip().startswith('#') for w in ln.split()}


def acronym_drops(bank, english):
    """Arabic explanations whose English source names an acronym that the
    Arabic text never mentions. Exam prep needs the acronym visible."""
    out = []
    for qid, text in bank.items():
        en = english.get(qid)
        if not en:
            continue
        for tok in set(re.findall(r'\b[A-Z][A-Z0-9]{1,7}\b', en)):
            if tok in ('A', 'I', 'OK', 'AND', 'OR'):
                continue
            if tok not in text:
                out.append((qid, tok))
                break
    return out


def ui_strings(path='lib/core/l10n/strings.dart'):
    """Arabic UI strings must use the same orthography as the bank: tanween on
    the alif, and the Arabic comma rather than the decimal separator."""
    text = open(path, encoding='utf-8').read()
    bad_tanween = text.count('\u0627\u064B')
    bad_comma = text.count('\u066B ') + text.count("\u066B'")
    # A sentence ends with a full stop, and the decimal separator only ever
    # sits between two digits.
    bad_trail = len(re.findall('\u060C[\'\"]{1,3},?[ \t]*$', text, re.M))
    stray = 0
    for i, ch in enumerate(text):
        if ch != '\u066B':
            continue
        prev = text[i - 1] if i else ''
        nxt = text[i + 1] if i + 1 < len(text) else ''
        if not (prev.isdigit() and nxt.isdigit()):
            stray += 1
    print(f"{'ui_tanween':16} {bad_tanween:5}  lib/core/l10n/strings.dart")
    print(f"{'ui_comma':16} {bad_comma:5}  lib/core/l10n/strings.dart")
    print(f"{'ui_trailcomma':16} {bad_trail:5}  lib/core/l10n/strings.dart")
    print(f"{'ui_decimal':16} {stray:5}  lib/core/l10n/strings.dart")

def main(path='assets/questions/i18n/ar.json'):
    data = json.load(open(path))
    finds = collections.defaultdict(list)
    for qid, text in data.items():
        t = text.strip()
        if not AR.search(t):
            finds['not_arabic'].append(qid); continue
        # Latin words, allowing the known product and protocol names.
        for w in LATIN.findall(t):
            pass
        for word in re.findall(r'[A-Za-z][A-Za-z0-9\-\.\+/]*', t):
            word = word.rstrip('.,:;!?')
            if word and word not in ALLOWED:
                finds['latin'].append((qid, word)); break
        if re.search(r'TODO|TBD|XXX|\?\?|\{[^}]*\}|<[^>]*>|lorem', t, re.I):
            finds['placeholder'].append(qid)
        if not END.search(t):
            finds['noend'].append(qid)
        sents = [s.strip() for s in re.split(r'(?<=[.!\u061F])\s+', t) if s.strip()]
        if len(sents) != len(set(sents)):
            finds['repeat'].append(qid)
        if re.search(r'  |\s[.,\u060C]', t):
            finds['dblspace'].append(qid)
        if re.search(r'\b(\S+)\s+\1\b', t):
            finds['dupword'].append(qid)
        if len(t) < 40:
            finds['short'].append(qid)
    total = len(data)
    english = {}
    import glob
    for f in sorted(glob.glob('assets/questions/*.json')):
        d = json.load(open(f))
        qs = d if isinstance(d, list) else d.get('questions', [])
        for q in qs:
            if q.get('explanation'):
                english[q['id']] = q['explanation']
    ui_strings()
    drops = acronym_drops(data, english)
    print(f'entries {total}')
    print(f"{'acronym_dropped':16} {len(drops):5}  {drops[:8]}")
    for k in ('not_arabic','placeholder','latin','noend','repeat','short','dblspace','dupword'):
        v = finds[k]
        print(f'{k:12} {len(v):5}  {v[:6]}')
    return finds

if __name__ == '__main__':
    main(*sys.argv[1:])
