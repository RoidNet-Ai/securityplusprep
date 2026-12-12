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
    print(f'entries {total}')
    for k in ('not_arabic','placeholder','latin','noend','repeat','short','dblspace','dupword'):
        v = finds[k]
        print(f'{k:12} {len(v):5}  {v[:6]}')
    return finds

if __name__ == '__main__':
    main(*sys.argv[1:])
