# Copy rules

The rules that keep user-facing text honest. They live here because the next copy
change reads this before it edits a sentence.

## 1. A number in copy is read from the constant that enforces it

A count, a size, a limit or a percentage printed in user-facing text comes from
the constant or data the app actually uses: `AppConfig.fullMockQuestionCount`,
`AppConfig.domainWeights`, `AppConfig.freeMocksPerDay`. Never type the number into
the string table twice, once for English and again for Spanish and Arabic.

## 2. The test names the sentences in every language

Each such claim has a test that reads the real value and fails when a sentence
disagrees, in the digits and wording that language uses: `exam_paper_claims_test`,
`domain_percent_claims_test`, `practice_sizes_test`, `paywall_claims_test`,
`locale_script_test`, `store_answers_match_code_test`. A claim without one is not
guarded, however right it looks today.

## 3. A new number in copy without a binding is the defect

Adding a number to a sentence is not a copy change, it is a code change: bind it
in the same commit, or do not add it. One of these was already wrong when it was
found, the bank size in the what-is-new note, which said 600 while the bank held
1,107 in all three languages; the rest were right by luck rather than by
construction, which is why they have tests now.

## 4. A check that only failed because something moved

Five faults in one day were found by a render or a run, never by reading a diff,
and each was invisible because nothing that could fail pointed at it: a string
table the tests read from the same place the screen does, a generator that
compares nothing, a seeding helper whose broken output nobody opened, a guide body
pasted into the wrong language's slot, and a plugin call that threw only when a
layout change brought its row into view.

The rule that follows: when a screen or a script changes, look at what it
produces, and when a test is meant to guard something, break the thing once and
watch it go red. A guard nobody has seen fail is a comment with a schedule.

## 5. Lay out a run of text in its own direction

An English paragraph on an Arabic screen is laid out right to left unless it is
told otherwise, and a neutral character at its end, a full stop, takes the
paragraph's direction and lands on the left edge, which for that paragraph is the
start of the line. The reader saw a sentence that began with a full stop. The
string was correct; the layout was not.

`directionFor(text)` in `lib/core/l10n/direction.dart` takes the direction from the
text itself. Use it for stems, options, explanations and source lines. The mirror
case needs the same care: Arabic body text on an English screen, which is what the
glossary shows, must be laid out right to left there.

## 6. A converter at the string boundary is necessary and not sufficient

`localizeDigits` converts a finished string, so every number that goes through
`context.tr` or an explicit call is covered; a number interpolated straight into a
`Text` skips it entirely, and the screen shows Latin digits with every other gate
green. That is what happened in awscloudpractitioner on 2026-12-14: it had the
converter and the converter's own tests, but no scan over `lib/`, so seven call
sites rendered unlocalised numbers and nothing noticed until QA planted one. The
scan in `test/arabic_digit_guard_test.dart` is the half that catches the call
site; a marker that exempts one must carry its reason on the same line as
`no-digit-ok:`, and the scan rejects a bare marker.

## 7. The Arabic bank holds ASCII digits on purpose

The corpus is 2,182 Arabic explanations and 206 of them contain ASCII digits.
That is the stored shape, not a defect: `ExplanationText` runs each explanation
through `localizeDigits` before it reaches a `Text`, so a prose number renders
Arabic-Indic while an identifier stays as written ("SHA-256", "NIST SP 800-88",
"10.0.0.0/8"). The rule is the same one the string table follows: the data has to
be able to hold a name and a number, and only the boundary can tell them apart.
Migrating the corpus to Arabic-Indic would push that decision into the text,
where nobody can audit it.

The gate is `test/arabic_bank_digits_test.dart`, and it is deliberately narrow:
it asserts the converter is still in the explanation path and that it converts a
prose number while leaving a name alone. A corpus-wide pass/fail was written
first and thrown away, because it flagged IP ranges, NIST SP 800-88 and RAID 1
as defects: a gate that fails on correct data teaches everyone to ignore gates.

## What the paywall may not say, and what it now says

The fourth paywall bullet names read-aloud, not the absence of ads. That is a
deliberate substitution made on 2026-12-13 and it should not be "restored": a
request came in to advertise "No ads" as a Pro benefit, and `test/no_adfree_claims_test.dart`
bans that phrase in nine languages because Play policy forbids selling the removal
of ads as a paid benefit in these apps. The policy rule wins over the copy idea.
Read aloud is the better line anyway, because `lib/core/tts/read_aloud.dart`
enforces it: a free user who taps it reaches the paywall before any speech call.

## Committing when the commit depends on a test

Do not chain a commit onto a test through a pipe. `flutter test ... | tail` returns
the status of `tail`, which is always happy, so a failing suite can commit and push
a red tree. That happened on 2026-12-13 in the sibling app: an ad-removal phrase
went in, the gate fired, the pipe swallowed it, and the commit landed. Run the
suite as its own command and read its exit status, or `set -o pipefail` first.
