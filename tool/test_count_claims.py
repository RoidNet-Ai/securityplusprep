"""The count-claims gate.

The case that happened: awscloudpractitioner's store copy said 600 questions while the bank held
1,107, because the bank grew four times and nothing re-read the listing. The gate compares every
numeric question-count claim in store copy, fastlane metadata, docs and README with the bank's row
count, and it must fail on a mismatch rather than warn.

The exemptions matter as much as the failures: a mock length ("90 minutes for 65 questions") and a
threshold ("categories under 10 questions") are not bank claims, and a gate that fails on them gets
switched off within a week. Each exemption is proved here too, so it cannot silently swallow a real
claim.
"""
import json
import os
import sys
import tempfile
import unittest
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import count_claims_gate as g  # noqa: E402


def _row(i):
    return {
        'id': 'q%d' % i,
        'q': 'Question number %d about something the exam asks?' % i,
        'choices': ['A', 'B', 'C', 'D'],
        'answer': 0,
        'explanation': 'Because that is the answer the source gives.',
    }


class CountClaimTest(unittest.TestCase):
    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory()
        self.app = Path(self._tmp.name) / 'app'
        (self.app / 'assets' / 'questions').mkdir(parents=True)
        (self.app / 'fastlane' / 'metadata' / 'android' / 'en-US').mkdir(parents=True)
        (self.app / 'store' / 'fastlane' / 'metadata').mkdir(parents=True)

    def tearDown(self):
        self._tmp.cleanup()

    def _bank(self, n):
        (self.app / 'assets' / 'questions' / 'manifest.json').write_text(
            json.dumps({'categories': [{'id': 'd1', 'title': 'One'}]}), encoding='utf-8')
        (self.app / 'assets' / 'questions' / 'd1.json').write_text(
            json.dumps({'category': 'd1', 'questions': [_row(i) for i in range(n)]}), encoding='utf-8')

    def _write(self, rel, text):
        p = self.app / rel
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(text, encoding='utf-8')

    def _check(self):
        return g.check(str(self.app))

    def test_matching_claim_passes(self):
        self._bank(120)
        self._write('fastlane/metadata/android/en-US/full_description.txt',
                    'Exam prep: 120 original questions with explanations.\n')
        compared, exempt, problems = self._check()
        self.assertEqual(problems, [])
        self.assertEqual(compared, 1)

    def test_a_thousands_separator_is_read_as_one_number(self):
        self._bank(2202)
        self._write('fastlane/metadata/android/en-US/short_description.txt',
                    'Exam prep: 2,202 questions, timed exams.\n')
        compared, exempt, problems = self._check()
        self.assertEqual(problems, [])
        self.assertEqual(compared, 1)

    def test_a_stale_count_fails_and_names_the_file_and_line(self):
        self._bank(1107)
        self._write('fastlane/metadata/android/en-US/full_description.txt',
                    'Header line.\nExam prep: 600 original questions with explanations.\n')
        compared, exempt, problems = self._check()
        self.assertEqual(compared, 1)
        self.assertEqual(len(problems), 1)
        self.assertIn('full_description.txt:2', problems[0])
        self.assertIn('600', problems[0])
        self.assertIn('1107', problems[0])

    def test_a_plus_suffix_is_the_same_claim(self):
        self._bank(150)
        self._write('README.md', 'Ships 90+ practice questions.\n')
        compared, exempt, problems = self._check()
        self.assertEqual(len(problems), 1)

    def test_a_mock_length_is_exempt_and_reported(self):
        self._bank(1107)
        self._write('store/fastlane/metadata/en-US/description.txt',
                    "Mocks follow the exam's pace of 90 minutes for 65 questions.\n")
        compared, exempt, problems = self._check()
        self.assertEqual(problems, [])
        self.assertEqual(compared, 0)
        self.assertTrue(any('duration' in e for e in exempt), exempt)

    def test_a_threshold_is_exempt_and_reported(self):
        self._bank(1107)
        self._write('store/fastlane/README.md',
                    '- Listings mention only categories that are visible (categories under 10 questions are hidden).\n')
        compared, exempt, problems = self._check()
        self.assertEqual(problems, [])
        self.assertTrue(any('threshold' in e for e in exempt), exempt)

    def test_the_marker_exempts_a_line_and_is_reported(self):
        self._bank(1107)
        self._write('README.md', 'The daily set is 5 questions. <!-- count-claim-exempt: daily set, not the bank -->\n')
        compared, exempt, problems = self._check()
        self.assertEqual(problems, [])
        self.assertTrue(any('marker' in e for e in exempt), exempt)

    def test_an_arabic_claim_is_compared_too(self):
        self._bank(120)
        self._write('fastlane/metadata/android/ar/full_description.txt',
                    'تحضير للاختبار: 900 سؤال مع الشرح.\n')
        compared, exempt, problems = self._check()
        self.assertEqual(len(problems), 1)

    def test_no_bank_means_nothing_to_compare(self):
        self._write('README.md', 'Ships 120 questions.\n')
        self.assertIsNone(self._check())

    def test_a_changelog_entry_is_not_a_bank_claim(self):
        # realestateprep shipped "Watch a video to open +10 questions" in both changelogs on
        # Dec 17 2026 and the gate read it as a claim that the bank holds 10 questions.
        self._bank(294)
        self._write('fastlane/metadata/android/en-US/changelogs/default.txt',
                    '\u2728 294 questions in 7 sections, 106 free\n'
                    '\U0001f3ac Watch a video to open +10 questions\n')
        compared, exempt, problems = self._check()
        self.assertEqual(problems, [])
        # the whole file is exempt: a changelog states the size at that release, and every line in
        # it is about what changed then
        self.assertEqual(compared, 0)
        self.assertTrue(any('changelog' in e and 'changelogs/default.txt' in e for e in exempt), exempt)

    def test_a_per_section_figure_is_a_tier_claim(self):
        # securityplusprep: "Part of every section is open without payment (100 questions per
        # section)" is how much the free tier opens, not how big the 2,328-row bank is.
        self._bank(2328)
        self._write('fastlane/metadata/android/en-US/full_description.txt',
                    'Part of every section is open without payment (100 questions per section).\n')
        compared, exempt, problems = self._check()
        self.assertEqual(problems, [])
        self.assertEqual(compared, 0)
        self.assertTrue(any('tier' in e for e in exempt), exempt)

    def test_an_arabic_free_tier_figure_and_its_feature_number_are_both_exempt(self):
        # realestateprep: "106 \u0623\u0633\u0626\u0644\u0629 \u0645\u0641\u062a\u0648\u062d\u0629 \u0645\u062c\u0627\u0646\u064b\u0627 (35% ...)" then "\u064a\u0641\u062a\u062d 10 \u0623\u0633\u0626\u0644\u0629 \u0623\u062e\u0631\u0649"
        self._bank(294)
        self._write('fastlane/metadata/ios/ar/description.txt',
                    '\u2022 106 \u0623\u0633\u0626\u0644\u0629 \u0645\u0641\u062a\u0648\u062d\u0629 \u0645\u062c\u0627\u0646\u064b\u0627 (35% \u0645\u0646 \u0643\u0644 \u0642\u0633\u0645)\u060c '
                    '\u0648\u0641\u064a\u062f\u064a\u0648 \u0642\u0635\u064a\u0631 \u064a\u0641\u062a\u062d 10 \u0623\u0633\u0626\u0644\u0629 \u0623\u062e\u0631\u0649\n')
        compared, exempt, problems = self._check()
        self.assertEqual(problems, [])
        self.assertEqual(compared, 0)
        self.assertEqual(len(exempt), 2, exempt)

    def test_an_arabic_per_section_figure_is_a_tier_claim(self):
        # securityplusprep: "(100 \u0633\u0624\u0627\u0644 \u0641\u064a \u0643\u0644 \u0642\u0633\u0645)" - 100 questions in each
        # section, the same tier statement the English copy makes.
        self._bank(2328)
        self._write('fastlane/metadata/android/ar/full_description.txt',
                    '\u062c\u0632\u0621 \u0645\u0646 \u0643\u0644 \u0642\u0633\u0645 \u0645\u0641\u062a\u0648\u062d \u062f\u0648\u0646 \u062f\u0641\u0639 '
                    '(100 \u0633\u0624\u0627\u0644 \u0641\u064a \u0643\u0644 \u0642\u0633\u0645).\n')
        compared, exempt, problems = self._check()
        self.assertEqual(problems, [])
        self.assertEqual(compared, 0)
        self.assertTrue(any('tier' in e for e in exempt), exempt)

    def test_a_share_of_a_sample_is_not_a_bank_claim(self):
        # realestateprep README: "the correct answer is the unique longest option in 41 of 124
        # questions" is a share measured on a 124-question pass, not the current 294-row bank.
        self._bank(294)
        self._write('README.md',
                    'Answer-length check: the correct answer is the longest option in 41 of 124 questions (33.1%).\n')
        compared, exempt, problems = self._check()
        self.assertEqual(problems, [])
        self.assertEqual(compared, 0)
        self.assertTrue(any('share' in e for e in exempt), exempt)

    def test_a_real_stale_claim_next_to_the_word_free_still_fails(self):
        # the exemption is for a tier figure, not for the word: a plain bank claim still compares
        self._bank(1107)
        self._write('fastlane/metadata/android/en-US/full_description.txt',
                    'Free to start: 600 questions with explanations.\n')
        compared, exempt, problems = self._check()
        self.assertEqual(compared, 1)
        self.assertEqual(len(problems), 1)

    def test_a_feature_that_adds_questions_is_not_a_count(self):
        self._bank(294)
        self._write('README.md', 'A rewarded video opens +10 questions in a section.\n')
        compared, exempt, problems = self._check()
        self.assertEqual(problems, [])
        self.assertEqual(compared, 0)
        self.assertTrue(any('feature' in e for e in exempt), exempt)

    def test_a_docs_figure_is_not_a_listing_claim(self):
        # docs can state a guard's own coverage ("1,143 questions checked"), which is not the size
        # of the bank; the gate compares listing copy, so a docs figure must not fail it
        self._bank(1148)
        self._write('docs/content-guards.md', '| The interrogative matches its key | 1,143 questions |\n')
        compared, exempt, problems = self._check()
        self.assertEqual(problems, [])
        self.assertEqual(compared, 0)
