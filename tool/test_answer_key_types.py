"""The answer-key gate's row-type branch.

The case that happened: securityplusprep shipped six ordering rows and six matching rows, and the
gate read all twelve as single-choice, so it reported 21 problems over rows that were well formed.
A blind spot in a gate is worse than no gate, because it produces a number that looks like coverage.

So each shape is proved twice: a good row of that shape passes, and a broken row of that shape
fails for the reason that makes it broken.
"""
import json
import os
import sys
import tempfile
import unittest
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import answer_key_gate as g  # noqa: E402

SINGLE = {
    'id': 'q1', 'q': 'Which cipher is recommended for new deployments?',
    'choices': ['DES', 'AES', 'RC4', '3DES'], 'answer': 1,
    'explanation': 'AES is the modern standard; the others are deprecated.',
}

SEQUENCE = {
    'id': 'q2', 'type': 'sequence',
    'q': 'Put the incident response activities in the order the objectives list them.',
    'choices': ['Preparation', 'Detection', 'Containment', 'Recovery', 'Lessons learned'],
    'explanation': 'The objectives list preparation, detection, containment, recovery, lessons learned.',
}

MATCH = {
    'id': 'q3', 'type': 'match',
    'q': 'Match each web attack to the fix that stops it.',
    'pairs': [
        ['SQL injection', 'Parameterised queries'],
        ['Cross-site scripting', 'Output encoding'],
        ['Cross-site request forgery', 'Anti-forgery tokens'],
        ['Path traversal', 'Canonicalise the path'],
    ],
    'explanation': 'Each fix removes the mechanism rather than the symptom.',
}


class RowTypeTest(unittest.TestCase):
    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory()
        self.root = Path(self._tmp.name)

    def tearDown(self):
        self._tmp.cleanup()

    def _app(self, rows):
        """An app dir with one manifest and one category holding `rows`."""
        d = self.root / 'app' / 'assets' / 'questions'
        d.mkdir(parents=True)
        (d / 'manifest.json').write_text(
            json.dumps({'categories': [{'id': 'd1', 'title': 'Domain one'}]}), encoding='utf-8')
        (d / 'd1.json').write_text(json.dumps({'category': 'd1', 'questions': rows}), encoding='utf-8')
        return str(self.root / 'app')

    def _read(self, rows):
        return g._json_bank(self._app(rows))

    def _problems(self, rows):
        return self._read(rows)[3]

    def test_all_three_shapes_together_pass(self):
        self.assertEqual(self._problems([SINGLE, SEQUENCE, MATCH]), [])

    def test_sequence_and_match_rows_are_counted_and_judged(self):
        name, nq, checked, problems, unjudged = self._read([SINGLE, SEQUENCE, MATCH])
        self.assertEqual(problems, [])
        self.assertEqual(nq, 3)
        # only the single-choice row carries an answer index; the other two are judged on their own key
        self.assertEqual(checked, 1)
        self.assertIn('sequence 1', name)
        self.assertIn('match 1', name)

    def test_sequence_with_a_repeated_step_fails(self):
        row = dict(SEQUENCE, choices=['Preparation', 'Detection', 'Detection', 'Recovery'])
        problems = self._problems([row])
        self.assertTrue(any('sequence' in p and 'Detection' in p for p in problems), problems)

    def test_sequence_with_two_steps_fails(self):
        problems = self._problems([dict(SEQUENCE, choices=['Detection', 'Recovery'])])
        self.assertTrue(any('at least three' in p for p in problems), problems)

    def test_match_with_a_repeated_right_side_fails(self):
        row = dict(MATCH, pairs=[
            ['SQL injection', 'Parameterised queries'],
            ['Cross-site scripting', 'Parameterised queries'],
            ['Path traversal', 'Canonicalise the path'],
        ])
        problems = self._problems([row])
        self.assertTrue(any('right side' in p and 'Parameterised queries' in p for p in problems),
                        problems)

    def test_match_with_a_one_string_pair_fails(self):
        row = dict(MATCH, pairs=[
            ['SQL injection', 'Parameterised queries'],
            ['Cross-site scripting'],
            ['Path traversal', 'Canonicalise the path'],
        ])
        problems = self._problems([row])
        self.assertTrue(any('not two non-empty strings' in p for p in problems), problems)

    def test_unknown_type_is_a_failure_not_a_pass(self):
        problems = self._problems([dict(SINGLE, id='q9', type='sortable')])
        self.assertTrue(any("type 'sortable'" in p for p in problems), problems)

    def test_mcq_is_read_as_single_choice(self):
        self.assertEqual(self._problems([dict(SINGLE, type='mcq')]), [])

    def test_single_choice_still_needs_four_choices(self):
        problems = self._problems([dict(SINGLE, choices=['DES', 'AES', 'RC4'], answer=1)])
        self.assertTrue(any('has 3 choices' in p for p in problems), problems)

    def test_sequence_and_match_rows_need_an_explanation(self):
        problems = self._problems([dict(SEQUENCE, explanation=''), dict(MATCH, explanation='')])
        self.assertEqual(sum('has no explanation' in p for p in problems), 2, problems)


class ContradictoryRowTest(unittest.TestCase):
    """A row that declares a shape its key cannot live in is a defect, not a pass."""

    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory()
        self.root = Path(self._tmp.name)

    def tearDown(self):
        self._tmp.cleanup()

    def _problems(self, rows):
        d = self.root / 'app' / 'assets' / 'questions'
        d.mkdir(parents=True, exist_ok=True)
        (d / 'manifest.json').write_text(
            json.dumps({'categories': [{'id': 'd1', 'title': 'Domain one'}]}), encoding='utf-8')
        (d / 'd1.json').write_text(json.dumps({'category': 'd1', 'questions': rows}), encoding='utf-8')
        return g._json_bank(str(self.root / 'app'))[3]

    def test_sequence_row_with_an_answer_index_fails(self):
        problems = self._problems([dict(SEQUENCE, answer=1)])
        self.assertTrue(any('also records answer' in p for p in problems), problems)

    def test_match_row_with_an_answer_index_fails(self):
        problems = self._problems([dict(MATCH, answer=0)])
        self.assertTrue(any('also records answer' in p for p in problems), problems)
