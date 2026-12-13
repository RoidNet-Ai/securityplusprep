# Arabic read audit, by cluster

Companion to `tool/arabic_read_log.txt`, which records what was read. This
records what the reading changed, so the next person can see which clusters are
fragile rather than only that the file is complete.

Measured by diffing every commit that touched `assets/questions` between
2026-12-13 08:00 and 11:10, splitting changes into three kinds:

- **key**: the answer index changed, or a sequence's authored order, or a
  match's pairings. This is the bank being wrong.
- **English wording**: the question or its explanation changed.
- **Arabic wording**: only `assets/questions/i18n/ar.json` changed.

## The audited 2,172

| Commit | Cluster | Items read | Items changed | Key | English wording | Arabic wording |
| --- | --- | --- | --- | --- | --- | --- |
| 70d895b | Monitoring and logging | 132 | 13 | 0 | 0 | 13 |
| 3bf14ac | Monitoring, finished | 152 | 2 | 0 | 0 | 2 |
| b5d7bdf | Crypto, first 84 | 84 | 2 | 0 | 0 | 2 |
| d600f22 | Crypto, finished | 1 | 1 | 0 | 0 | 1 |
| b67ca50 | Symmetric vs المتماثل | - | 11 | 0 | 0 | 11 |
| f60b23e | Named algorithms restored | 9 | 9 | 0 | 0 | 9 |
| 48427ab | Physical and hardening, first 56 | 56 | 2 | 0 | 0 | 2 |
| bbe3966 | Physical, legal and risk | 200 | 6 | 0 | 0 | 6 |
| dcbacca | Threat intelligence | 54 | 3 | 0 | 0 | 3 |
| 69859e1 | Identity and access, first half | 72 | 3 | 0 | 0 | 3 |
| 97ab13b | Social engineering, first batch | 18 | 1 | 0 | 0 | 1 |
| a3ef050 | Social engineering, finished | 27 | 2 | 0 | 0 | 2 |
| bb98b37 | Malware, third batch | 18 | 1 | 0 | 0 | 1 |
| e63daca | Governance, second batch | - | 1 | 0 | 0 | 1 |
| 6c39d0a | Cloud, first batch | - | 2 | 0 | 0 | 2 |
| f1bcfca | Cloud, second batch | - | 3 | 0 | 0 | 3 |
| cfaf943 | Access control term | 12 | 15 | 0 | 0 | 15 |
| 73d2137 | Firewall term | 7 | 7 | 0 | 0 | 7 |
| c10f4ff | Firewall plurals and exploit vs vulnerability | 6 | 7 | 0 | 0 | 7 |
| 61e5e0b | hash is تجزئة everywhere | 39 | 44 | 0 | 0 | 44 |
| 590d5b8 | Exam acronyms in Latin | - | 54 | 0 | 0 | 54 |
| e6bd831 | Acronym sweep | - | 11 | 0 | 0 | 11 |
| f861857 | FIDO2 stays Latin | 2 | 1 | 0 | 0 | 1 |
| dd2a79e | English anchors match the part of speech | - | 4 | 0 | 0 | 4 |
| 160b6e3 | Definite article in the coverage check | 5 | 5 | 0 | 0 | 5 |
| b6b4603 | IP addresses and CIDR are identifiers | - | 1 | 0 | 0 | 1 |
| 77d6ab1 | symmetric in sp-048 | 1 | 1 | 0 | 0 | 1 |
| 6cf02ec | Firewall named in words, sp-067 and sp-095 | 2 | 2 | 0 | 0 | 2 |
| dfec3de | Final naming batch | 8 | 8 | 0 | 0 | 8 |

Totals: **228 items changed, 0 key changes, 0 English wording changes, 228
Arabic wording changes.** Where a row says "-", the commit did not state a read
count; the items changed are counted from its diff.

The finding worth keeping: across 2,172 items read beside their English, not one
answer key was wrong. The bank was right about the answers and wrong about the
Arabic, mostly by spelling an acronym out in Arabic letters where a candidate
says it in Latin (SOC, SOAR, ECDHE, PFS, CASB, CSPM, FIDO2, TLP RED) or by
using two Arabic words for one English term (hash, access control, firewall,
symmetric).

## The 129 added since

129 sequence and matching items were written and re-read on 2026-12-13. Five of
them were then changed, all because they repeated an existing item closely
enough to be the same question twice:

| Commit | Item | Why |
| --- | --- | --- |
| 5191808 | mq-151 | repeated mq-109 (control categories) |
| 5191808 | mq-159 | repeated mq-113 (cloud service models) |
| 80ada20 | sq-132 | repeated sq-104 (AAA order) |
| 80ada20 | mq-152 | repeated the control-type matching in mq-104 and mq-109 |
| 80ada20 | sq-152 | repeated sq-107 (document hierarchy) |

All five were structural replacements: new question, new key, new Arabic. None
was a wording fix, and the answer-key gate caught two of them mechanically while
the other three came from reading.

`test/arabic_read_coverage_test.dart` makes the list a gate: an item that is not
in the baseline and has no read entry fails the lane, so the next batch cannot
land unaudited.

## What this does not say

No native Arabic reader has checked any of it. This is one agent reading its own
work and the earlier work of the same agent; the counts above are changes made,
not errors found by an independent reviewer.
