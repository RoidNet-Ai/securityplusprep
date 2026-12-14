# Bank coverage debt

Tracked debt for the question bank, measured so it does not have to be
remembered. Read at 2026-12-14 16:23 +03 on a bank of 2,328 questions, against
CompTIA's SY0-801 objectives document version 2.0.

## Domain sizing

V8 weights are 16/24/19/27/14 per cent. The bank is V8-shaped but not yet at
those weights:

| Domain | Questions | Share | V8 weight | Delta |
| --- | --- | --- | --- | --- |
| 1.0 General Security Concepts | 422 | 18.1% | 16% | +2.1 points, 51 over |
| 2.0 Threats, Vulnerabilities, and Attacks | 548 | 23.5% | 24% | -0.5, 11 under |
| 3.0 Security Architecture | 459 | 19.7% | 19% | +0.7, 17 over |
| 4.0 Security Operations | 562 | 24.1% | 27% | -2.9, 67 under |
| 5.0 Security Program Management and Oversight | 337 | 14.5% | 14% | +0.5, 12 over |

Domain 4 is the largest domain on the exam and the one that is short. Filling
it with thin questions to reach 27% would be worse than the deficit; the fix is
the standing audit programme's, not a same-day scramble.

## Objective mapping

| Mapping | Questions | Share |
| --- | --- | --- |
| Cites a V8 objective number | 1,260 | 54.1% |
| Cites a domain only | 992 | 42.6% |
| Cites neither | 76 | 3.3% |

The 76 are performance-test style items whose source line names an IANA
registry or an RFC rather than a domain, which is honest for that kind of item.
The 992 domain-only rows are the real debt: they are mapped to a domain and not
to an objective, so nothing can check them against the objectives document.

All cited objective numbers fall inside V8's 27 objectives. The last V7-era
citations were seven items on 1.4, which V8 does not have (V8 domain 1 has
1.1-1.3); they now cite 1.3, where V8 puts cryptographic solutions. One
quishing item moved from 2.4 to 2.5, where the V8 document lists it beside
smishing, vishing, whaling, impersonation and deepfake.

## Objective 2.6, AI usage

37 questions cite 2.6. Against the ten bullets the V8 document lists under it,
counted by keyword over stem, options and explanation:

| Bullet | Questions |
| --- | --- |
| Model manipulation | 2 |
| Poisoning | 13 |
| Prompt injection | 12 |
| Data loss | 5 |
| Bias | 2 |
| Explainability | 3 |
| Hallucinations | 5 |
| Jailbreaking | 2 |
| Evasion | 7 |
| Privacy | 4 |

Explainability, evasion and privacy had nothing before 2026-12-14; fifteen items
were added that day, five per bullet, in assets/questions/d2.json (ai-201 to
ai-215). The keyword counts are a lower bound: a question can cover a bullet
without using its word.

## Arabic coverage

2,182 of 2,328 questions have an Arabic explanation (93.7%), the rest fall back
to English at render time. The fifteen added on 2026-12-14 are English only;
translating exam content is not this lane's work.
