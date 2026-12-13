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
