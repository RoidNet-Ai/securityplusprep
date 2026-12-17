"""The answer-key gate's positional Dart reader.

The case that happened: islamicquiz keeps its bank as positional `Q(id, cat, q, options, answer, why,
sourceAr, sourceEn, links)` consts, split across lib/core/questions.dart and the `part` file it
declares. The named-Question reader found the file, found no rows, and reported 0 questions, so the
app shipped with no key check at all.

So the shape is proved both ways: a positional row that is well formed passes, and each way a row
can be broken fails for its own reason.
"""
import os
import sys
import tempfile
import unittest
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import answer_key_gate as g  # noqa: E402

HEADER = """class Q {
  const Q(
    this.id,
    this.cat,
    this.q,
    this.options,
    this.answer,
    this.why,
    this.sourceAr,
    this.sourceEn,
    this.sourceLinks,
  );
  final String id, cat, q, why, sourceAr, sourceEn;
  final List<String> options, sourceLinks;
  final int answer;
}
"""

GOOD_ROW = """  Q(
    'an_e2',
    'anbiya',
    'Which prophet is described as the seal of the prophets?',
    ['Muhammad', 'Musa', 'Isa', 'Ibrahim'],
    0,
    'The Quran describes Muhammad as the messenger of God and the seal of the prophets.',
    'القرآن الكريم: سورة الأحزاب، ٤٠',
    'Quran: Al-Ahzab 40',
    ['https://quran.com/33/40'],
  ),
"""


class PositionalRowTest(unittest.TestCase):
    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory()
        self.app = Path(self._tmp.name) / 'app'
        (self.app / 'lib' / 'core').mkdir(parents=True)

    def tearDown(self):
        self._tmp.cleanup()

    def _bank(self, rows, part_rows=None, extra_files=()):
        main = HEADER + 'const reviewed = <Q>[\n' + rows + '];\n'
        if part_rows is not None:
            main = HEADER.replace('class Q {', "part 'generated.dart';\n\nclass Q {") \
                + 'const reviewed = <Q>[\n' + rows + '];\n'
            (self.app / 'lib' / 'core' / 'generated.dart').write_text(
                'part of "questions.dart";\n\nconst generated = <Q>[\n' + part_rows + '];\n',
                encoding='utf-8')
        (self.app / 'lib' / 'core' / 'questions.dart').write_text(main, encoding='utf-8')
        return g._dart_bank(str(self.app))

    def test_a_well_formed_positional_row_passes(self):
        name, nq, checked, problems, _unjudged = self._bank(GOOD_ROW)
        self.assertEqual(problems, [])
        self.assertEqual(nq, 1)
        self.assertEqual(checked, 1)
        self.assertIn('positional Q(...) rows 1', name)

    def test_rows_in_a_part_file_are_read(self):
        second = (GOOD_ROW.replace('an_e2', 'an_e3')
                  .replace('Which prophet is described as the seal of the prophets?',
                           'Which prophet built the ark?'))
        name, nq, checked, problems, _unjudged = self._bank(GOOD_ROW, part_rows=second)
        self.assertEqual(problems, [])
        self.assertEqual(nq, 2)
        self.assertEqual(checked, 2)

    def test_answer_index_out_of_range_fails(self):
        bad = GOOD_ROW.replace("    0,\n", "    7,\n", 1)
        _name, _nq, checked, problems, _unjudged = self._bank(bad)
        self.assertTrue(any('not an index into its 4 choices' in p for p in problems), problems)
        self.assertEqual(checked, 0)

    def test_a_repeated_option_fails(self):
        bad = GOOD_ROW.replace("['Muhammad', 'Musa', 'Isa', 'Ibrahim']",
                               "['Muhammad', 'Musa', 'Musa', 'Ibrahim']")
        problems = self._bank(bad)[3]
        self.assertTrue(any('identical options' in p for p in problems), problems)

    def test_a_row_with_the_wrong_number_of_arguments_fails(self):
        # one argument short: the sourceLinks list is gone, so every value after it shifts
        short = GOOD_ROW.replace("    ['https://quran.com/33/40'],\n", "")
        problems = self._bank(short)[3]
        self.assertTrue(any('takes 9' in p for p in problems), problems)

    def test_a_row_with_no_question_text_fails(self):
        bad = GOOD_ROW.replace("'Which prophet is described as the seal of the prophets?'", "''")
        problems = self._bank(bad)[3]
        self.assertTrue(any('has no question text' in p for p in problems), problems)

    def test_a_row_with_no_explanation_fails(self):
        bad = GOOD_ROW.replace(
            "'The Quran describes Muhammad as the messenger of God and the seal of the prophets.'",
            "''")
        problems = self._bank(bad)[3]
        self.assertTrue(any('has no explanation' in p for p in problems), problems)

    def test_a_repeated_id_fails(self):
        problems = self._bank(GOOD_ROW + GOOD_ROW)[3]
        self.assertTrue(any('appears twice' in p for p in problems), problems)
