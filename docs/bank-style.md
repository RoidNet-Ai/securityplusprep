# Bank style rules

The rules that keep the Arabic bank consistent, and the reason each exists. They
live here because the next batch of items needs them more than the code does.

## 1. Numerals

Arabic-Indic in the Arabic interface, Latin in English and Spanish, and a Latin
name keeps its Latin digits: SHA-256, TLS 1.2, 802.1X, IPv4, 10.0.0.0/8. A
candidate types SHA-256 into a search box and meets it on the paper, so
rendering it SHA-٢٥٦ makes the app look translated and breaks the thing the
explanation is for. Implemented in `lib/core/l10n/digits.dart`; the exception
list is in that file.

## 2. An exam acronym stays in Latin letters

In Arabic prose an acronym is written in Latin: SOC, SOAR, SIEM, ECDHE, PFS,
CASB, CSPM, FIDO2, TLP RED, DLP, MFA. Not spelled out in Arabic letters, not
half-transliterated. The paper the candidate sits prints the acronym, so the
Arabic explanation has to match what their eye will look for.

When a new acronym appears, add it to `tool/arabic_terms.txt`. That file is the
allowlist the preflight reads, and adding a term there is the whole change: a
Latin word that is not on the list fails `tool/arabic_preflight.py`.

This rule exists because the audit found 65 items that spelled an acronym out in
Arabic letters, more than any other single defect.

## 3. One English term, one Arabic word

Every English security term gets exactly one Arabic rendering across the bank,
recorded in `tool/arabic_glossary.json` with its variants and whether the scan
treats a variant as a failure or a report. The four that drifted most, and are
the ones to check first in a new batch:

| English | Canonical Arabic | Items repaired |
| --- | --- | --- |
| hash | تجزئة | 44 |
| access control | التحكم بالوصول | 15 |
| firewall | see the glossary entry | 7 |
| symmetric | التشفير المتناظر | 11 |

Those four are the fragile clusters. If a batch introduces a second Arabic word
for any of them, the glossary scan reports it and a human decides; if it is
marked strict, the test fails.

## What the audit established

Across 2,172 items read beside their English, 228 were changed and **not one
answer key was among them**: no answer index, no sequence order, no pairing. The
bank's answers were sound and its Arabic was not. Details per cluster are in
`docs/audit-clusters.md`.

## What these rules do not cover

No native Arabic reader has checked the bank. These rules encode what one agent
decided while reading; a native reader may disagree with a rendering, and that
disagreement should update the glossary rather than be argued with.
