# Arabic notes - securityplusprep

Read this before changing an Arabic string in this app.

## The rule for this app, and how it differs from the rest of the fleet

The exam is sat in English, so a technical term has to stay recognisable as the English term.
An Arabic explanation that renders "watering hole attack" as pure Arabic and never says the
English is worse than one that keeps both, because the learner meets the English on the exam
day and has to map it back. So: English term present and spelled as CompTIA spells it, Arabic
prose around it. Where the existing text keeps the term (TCP 77, UDP 54, TLS 51, DNS 32) it is
right and stays.

The prose register in this file is formal Arabic, unlike toddlerspeech. A sudden colloquial
sentence inside a formal explanation would be a defect of its own, so new sentences match the
sentences beside them.

Factual content is not ours to improve. If an explanation states something that cannot be
traced to the SY0-801 objectives or an authoritative reference, it gets flagged, not corrected.

## The 131 untranslated explanations

2328 questions carry an English explanation; assets/questions/i18n/ar.json holds 2197. The app
falls back to English (lib/core/l10n/explanation_text.dart: `map[question.id] ??
question.explanation`), so a missing translation is debt rather than a blank screen. The note in
strings.dart used to say "The app and the explanations are translated", which was not true with
131 English explanations behind an Arabic UI; it now says most are translated and that an
untranslated one appears in English, in all three languages.

## The truncation class - the defect this app cannot afford

A translation that stops after the correct answer and drops the distractor analysis loses the
teaching: the half that says why the other three answers are wrong. Found two ways.

- The digit comparison: 70 entries whose Arabic numbers differ from the English. 44 of those
  were real (42 truncations, 2 dropped specifics), 25 were the tool's own noise, 1 was a
  punctuation collision. Digits must be normalised before comparing, or ٢٠٤٨ against 2048
  counts as a difference.
- The length ratio, which works far better: Arabic below 0.55 of the English length. 93 entries
  qualified and every one read was a truncation. The sentence-count comparison does not work at
  all - Arabic legitimately joins two English sentences with a comma, so 8 of 8 sampled "two
  sentences short" entries were complete.

106 entries changed in the pass. Both classes are now closed: the remaining low-ratio entries
are shorter Arabic, not missing Arabic, and a sample above the threshold found nothing missing.

## What else was fixed here

- 27 explanations wrote numbers with Arabic-Indic digits, and 18 with the Arabic thousands and
  decimal separators (٬ and ٫). Both converted: the owner rule is Latin digits in every
  language, separators included.
- d2q-0216 rendered "skimming" as «التنشيط» (activation) while d2q-0221 rendered it «سحب
  البيانات عند الدفع». One attack, two names, one of them wrong. Fixed to the d2q-0221
  wording; the variance is the argument for a term map derived from the corpus.

## Open, and deliberately not started

- The English-term insertion for the 1507 explanations that contain no Latin term. The glossary
  as it stands has 123 rows and matches only 33 of them, so it cannot carry the job.
- The term-variance list: take the technical terms out of the English explanations, find every
  Arabic rendering each one gets, and report the terms with more than one. A few hundred rows,
  each one a defect that already exists, rather than a study aid that might help.
