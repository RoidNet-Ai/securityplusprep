#!/usr/bin/env python3
"""Scan the Arabic explanation bank against the agreed terminology.

For each glossary entry: how many items use the canonical rendering, and how
many use a variant. Nothing is changed here; the report is the product.
"""
import json
import sys

GLOSSARY = 'tool/arabic_glossary.json'
BANK = 'assets/questions/i18n/ar.json'


def main() -> int:
    glossary = json.load(open(GLOSSARY, encoding='utf-8'))
    bank = json.load(open(BANK, encoding='utf-8'))
    print(f"{'term':14} {'canonical':22} {'items':>6} {'variants':>9}  detail")
    total_variant_items = 0
    strict_hits = []
    for e in glossary['entries']:
        canon = sum(1 for v in bank.values() if e['canonical'] in v)
        per_variant = []
        variant_items = set()
        for var in e['variants']:
            ids = [k for k, v in bank.items() if var in v]
            if ids:
                per_variant.append(f"{var}={len(ids)}")
                variant_items.update(ids)
        total_variant_items += len(variant_items)
        if variant_items and e.get('strict'):
            strict_hits.extend(sorted(variant_items))
        print(f"{e['en']:14} {e['canonical']:22} {canon:6} {len(variant_items):9}  "
              f"{', '.join(per_variant) if per_variant else '-'}"
              f"{'  [STRICT]' if e.get('strict') else ''}")
    print(f"\nitems using a non-canonical word: {total_variant_items}")
    if strict_hits:
        print(f"strict violations: {len(strict_hits)} -> {', '.join(strict_hits)}")
    return 1 if strict_hits else 0


if __name__ == '__main__':
    sys.exit(main())
