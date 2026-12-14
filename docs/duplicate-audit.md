# Near-duplicate stems in the question bank

Measured 2026-12-13 over `assets/questions/d*.json`, 2,301 items. Nothing has been
merged: this is the measurement, kept so the numbers are not lost.

## Method

Stems are normalised (lower case, hyphens and apostrophes read as word breaks,
punctuation dropped, stop words removed) and compared three ways: token
containment, Jaccard, and a character-level ratio on the raw stems. A pair counts
when the normalised stems are identical once digits are masked (a template clone,
the same question with different numbers), or when containment is at least 0.9 and
the ratio at least 0.65, or when the ratio alone reaches 0.85. Candidate pairs come
from an inverted index, so every pair sharing a content word is examined.

## Numbers

- pairs flagged: **326**
- of those, template clones (only the numbers differ): **212**
- reworded duplicates (same question, different words): **114**
- distinct questions involved: **173**
- clusters: **54**, the largest holding 11 questions
- collapsing every cluster to one item would remove **119** items

## What is a gate, and what is a record

The numbers above come from a broad measure that combines three rules, and they are a
record of one measurement on 2026-12-13, not a gate. A narrower check now runs as a
gate: `test/masked_clone_gate_test.dart` masks every number in a stem and fails when a
stem becomes identical to another one, which is the template-clone case described
above. On 2026-12-14 it found 10 groups of two, and those are listed in
`tool/dup_masked_baseline.txt` so the gate reports a new clone rather than the past.

The gap between 10 and the 212 template clones claimed above is the width of the
measure, not a contradiction in the data: the audit's rule also counts pairs whose
stems are similar rather than identical once masked. Anyone relying on either number
should say which rule produced it.

## What the measure catches, and what it does not

It catches a question reworded slightly, and it catches a template clone such as the
risk formula asked five times with different numbers.

It does **not** catch a paraphrase. Two items seen on one search screen are the proof:
`sp-047` "What does the principle of non-repudiation primarily provide?" and `sp-073`
"What does 'non-repudiation' provide?" are flagged (ratio 0.70, containment 1.0),
but "Which statement correctly distinguishes symmetric from asymmetric encryption?"
and "What is the primary difference between symmetric and asymmetric encryption?"
are not, because they share almost no wording. A lexical gate will never see those.

A second signal exists and is too broad on its own: pairs sharing a source reference
and at least two identical answer choices number **519 pairs over 446 questions**, because
items on the same objective legitimately reuse distractors. Narrowing it to three
shared choices plus a lower lexical bar is the next thing to try.

## The reworded pairs, strongest first

| ratio | one | the other |
| --- | --- | --- |
| 0.98 | `rm-107` A risk has an SLE of $20,000 and happens 2 time(s) per year (ARO). Wha | `rm-113` A risk has an SLE of $40,000 and happens 0.2 time(s) per year (ARO). W |
| 0.98 | `rm-107` A risk has an SLE of $20,000 and happens 2 time(s) per year (ARO). Wha | `rm-109` A risk has an SLE of $50,000 and happens 0.25 time(s) per year (ARO).  |
| 0.97 | `rm-108` A risk has an SLE of $15,000 and happens 0.1 time(s) per year (ARO). W | `rm-112` A risk has an SLE of $12,000 and happens 4 time(s) per year (ARO). Wha |
| 0.97 | `rm-158` An attacker guesses 50,000 passwords per second. How many seconds to t | `rm-154` An attacker guesses 10,000 passwords per second. How many seconds to t |
| 0.97 | `rm-153` An attacker guesses 1,000 passwords per second. How many seconds to tr | `rm-155` An attacker guesses 100,000 passwords per second. How many seconds to  |
| 0.97 | `rm-108` A risk has an SLE of $15,000 and happens 0.1 time(s) per year (ARO). W | `rm-110` A risk has an SLE of $8,000 and happens 3 time(s) per year (ARO). What |
| 0.97 | `rm-110` A risk has an SLE of $8,000 and happens 3 time(s) per year (ARO). What | `rm-113` A risk has an SLE of $40,000 and happens 0.2 time(s) per year (ARO). W |
| 0.97 | `rm-154` An attacker guesses 10,000 passwords per second. How many seconds to t | `rm-155` An attacker guesses 100,000 passwords per second. How many seconds to  |
| 0.97 | `rm-158` An attacker guesses 50,000 passwords per second. How many seconds to t | `rm-153` An attacker guesses 1,000 passwords per second. How many seconds to tr |
| 0.96 | `rm-109` A risk has an SLE of $50,000 and happens 0.25 time(s) per year (ARO).  | `rm-110` A risk has an SLE of $8,000 and happens 3 time(s) per year (ARO). What |
| 0.96 | `rm-107` A risk has an SLE of $20,000 and happens 2 time(s) per year (ARO). Wha | `rm-108` A risk has an SLE of $15,000 and happens 0.1 time(s) per year (ARO). W |
| 0.96 | `rm-112` A risk has an SLE of $12,000 and happens 4 time(s) per year (ARO). Wha | `rm-113` A risk has an SLE of $40,000 and happens 0.2 time(s) per year (ARO). W |
| 0.96 | `rm-107` A risk has an SLE of $20,000 and happens 2 time(s) per year (ARO). Wha | `rm-111` A risk has an SLE of $100,000 and happens 0.05 time(s) per year (ARO). |
| 0.96 | `rm-111` A risk has an SLE of $100,000 and happens 0.05 time(s) per year (ARO). | `rm-112` A risk has an SLE of $12,000 and happens 4 time(s) per year (ARO). Wha |
| 0.96 | `rm-110` A risk has an SLE of $8,000 and happens 3 time(s) per year (ARO). What | `rm-111` A risk has an SLE of $100,000 and happens 0.05 time(s) per year (ARO). |
| 0.96 | `rm-109` A risk has an SLE of $50,000 and happens 0.25 time(s) per year (ARO).  | `rm-112` A risk has an SLE of $12,000 and happens 4 time(s) per year (ARO). Wha |
| 0.96 | `rm-153` An attacker guesses 1,000 passwords per second. How many seconds to tr | `rm-157` An attacker guesses 600 passwords per second. How many seconds to try  |
| 0.95 | `pt-035` Which port does LDAPS (LDAP over TLS) use? | `pt-070` Which TCP port does LDAPS (LDAP over TLS) use? |
