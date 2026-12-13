#!/usr/bin/env python3
"""Run the Arabic bank guards locally, before spending a CI run on them.

Mirrors the assertions in test/arabic_bank_test.dart and
test/arabic_glossary_test.dart. Flutter is not available in the agent's
sandbox, so this is the only way to know a bank edit passes the guards
without waiting eight minutes for CI. If a rule changes in the Dart test,
change it here too; this file is a copy, not the source of truth.

Exit code 1 on any failure, and each failure prints the item id and the
reason, which is what the Dart test's `reason` does.
"""
import json
import re
import sys

BANK = 'assets/questions/i18n/ar.json'
TERMS = 'tool/arabic_terms.txt'
GLOSSARY = 'tool/arabic_glossary.json'

ARABIC = re.compile(r'[\u0600-\u06FF]')
LATIN_WORD = re.compile(r'[A-Za-z][A-Za-z0-9\-\.\+/]*')
PLACEHOLDER = re.compile(r'TODO|TBD|XXX|\?\?|\{[^}]*\}|<[^>]*>|lorem', re.I)
ENDS_SENTENCE = re.compile(r'[.!?\u061F]$')
DOUBLED_SPACE = re.compile(r'  ')
SPACE_BEFORE_PUNCT = re.compile(r'\s[.,\u060C]')
REPEATED_WORD = re.compile(r'\b(\S+)\s+\1\b')


def main() -> int:
    bank = json.load(open(BANK, encoding='utf-8'))
    allowed = set()
    for line in open(TERMS, encoding='utf-8'):
        line = line.strip()
        if line and not line.lstrip().startswith('#'):
            allowed.update(line.split())
    glossary = json.load(open(GLOSSARY, encoding='utf-8'))

    failures = []

    def fail(check, detail):
        failures.append((check, detail))

    for key, value in bank.items():
        text = value.strip()
        if not ARABIC.search(text):
            fail('is Arabic', f'{key}: no Arabic letters')
        if PLACEHOLDER.search(text):
            fail('is Arabic', f'{key}: placeholder marker')
        for match in LATIN_WORD.finditer(value):
            word = re.sub(r'[.,:;!?]+$', '', match.group(0))
            if word and word not in allowed:
                fail('untranslated English', f'{key}: "{word}"')
                break
        if not ENDS_SENTENCE.search(text):
            fail('ends like a sentence', key)
        if DOUBLED_SPACE.search(value) or SPACE_BEFORE_PUNCT.search(value):
            fail('spacing', f'{key}: spacing')
        elif REPEATED_WORD.search(value):
            fail('spacing', f'{key}: repeated word')

    entries = glossary['entries']
    for entry in entries:
        if entry.get('strict') is not True:
            continue
        for variant in entry['variants']:
            for key, value in bank.items():
                if variant in value:
                    fail('glossary strict', f'{key}: "{entry["en"]}" written as "{variant}"')
        canonical = entry['canonical']
        if not any(canonical in value for value in bank.values()):
            fail('glossary canonical used',
                 f'the bank never uses "{canonical}" for "{entry["en"]}"')

    # The one analyze failure this project has hit from a new file: importing
    # package:flutter/material.dart, which is deprecated here in favour of
    # material_ui, and which fails the build on an info-level finding. Flutter
    # is not installed in the agent sandbox, so analyze cannot be run before a
    # push; this catches the case that actually happened.
    import pathlib
    for path in list(pathlib.Path('lib').rglob('*.dart')) + list(pathlib.Path('test').rglob('*.dart')):
        text = path.read_text(encoding='utf-8')
        if "package:flutter/material.dart" in text or "flutter_localizations" in text:
            fail('deprecated import', f'{path}: import material_ui instead')

    for check, detail in failures[:40]:
        print(f'{check}: {detail}')
    if failures:
        print(f'\n{len(failures)} failures')
        return 1
    print(f'all preflight checks pass: {len(bank)} items, {len(entries)} glossary entries')
    return 0


if __name__ == '__main__':
    sys.exit(main())
