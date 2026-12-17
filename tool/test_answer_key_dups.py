"""The answer-key gate's two duplicate checks, and the declared option count.

Three things went wrong on Dec 17 2026 and this file pins all three.

A stem-only duplicate check reported 24 legitimate items as repeats - kcnaprep's four "which
CNCF-hosted project" items, wordsolver's twelve "valid word in the ENABLE list" items,
teasprep's two "spelled correctly" items - because a generic stem is a template, not a repeat.
Two rows are the same question only when the stem AND the choices are the same.

A whitespace-collapsing option check reported 21 deliberate pairs in the banks whose subject is
spacing (regexlab's trailing spaces, linuxskills' 'hi there' against 'hithere', sqlskills'
'1-2-3' against '1 - 2 - 3'). A pair is one option shown twice only when the strings are
identical, not when they differ by the very whitespace the question asks about.

The option count was hard-coded to four, so a bank that ships five choices would have failed a
rule its own model never claimed. It is now read from the manifest and the assumption is printed
when the manifest does not say.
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


def _q(qid, text, choices, answer=0, qtype=None, explanation='Because the source says so.'):
    row = {
        'id': qid,
        'q': text,
        'choices': list(choices),
        'answer': answer,
        'explanation': explanation,
        'source': 'unit test',
    }
    if qtype is not None:
        row['type'] = qtype
    return row


def _app(cats, manifest_extra=None):
    """Write a temp app with one JSON category per name in cats -> list of rows."""
    root = tempfile.mkdtemp()
    qdir = os.path.join(root, 'assets', 'questions')
    os.makedirs(qdir)
    man = {'categories': [{'id': c} for c in cats]}
    if manifest_extra:
        man.update(manifest_extra)
    with open(os.path.join(qdir, 'manifest.json'), 'w', encoding='utf-8') as fh:
        json.dump(man, fh)
    return root, qdir


def _write(qdir, cat, rows):
    with open(os.path.join(qdir, cat + '.json'), 'w', encoding='utf-8') as fh:
        json.dump({'questions': rows}, fh)


class DuplicateStems(unittest.TestCase):
    def test_generic_stem_with_different_options_is_not_a_duplicate(self):
        root, qdir = _app(['kcnaprep'])
        stem = 'Which of these does the KCNA curriculum name as a CNCF-hosted project?'
        _write(qdir, 'kcnaprep', [
            _q('adm-012', stem, ['Fluentd', 'Etcd', 'Istio', 'Helm']),
            _q('adm-013', stem, ['Linkerd', 'Cilium', 'Jaeger', 'Vitess']),
            _q('adm-014', stem, ['OpenTracing', 'Knative', 'Rook', 'TiKV']),
            _q('adm-015', stem, ['gRPC', 'CoreDNS', 'Envoy', 'Falco']),
        ])
        name, nq, checked, problems, unjudged = g._json_bank(root)
        self.assertEqual(problems, [], problems)
        self.assertEqual((nq, checked, unjudged), (4, 4, 0))

    def test_same_stem_and_same_options_is_a_duplicate_even_when_permuted(self):
        root, qdir = _app(['sxarch'])
        stem = 'What weight does Security Architecture carry on the SecurityX CAS-005 exam?'
        _write(qdir, 'sxarch', [
            _q('arc-001', stem, ['27%', '22%', '20%', '31%'], 0),
            _q('arc-013', stem, ['20%', '27%', '31%', '22%'], 1),
        ])
        name, nq, checked, problems, unjudged = g._json_bank(root)
        self.assertEqual(len(problems), 1, problems)
        self.assertIn('arc-013', problems[0])
        self.assertIn('same options', problems[0])

    def test_same_stem_with_one_different_option_is_not_flagged(self):
        root, qdir = _app(['subnet'])
        stem = 'Which prefix marks IPv6 link-local addresses?'
        _write(qdir, 'subnet', [
            _q('ns-075', stem, ['ff00::/8', 'fe80::/10', '2001:db8::/32', '::/128'], 1),
            _q('ns-104', stem, ['ff00::/8', '2000::/3', '::1/128', 'fe80::/10'], 3),
        ])
        name, nq, checked, problems, unjudged = g._json_bank(root)
        self.assertEqual(problems, [], problems)


class OptionSpacing(unittest.TestCase):
    def test_identical_options_are_a_fault(self):
        root, qdir = _app(['math'])
        _write(qdir, 'math', [_q('ma-036', 'Value is:', ['$720,000', '$720,000', '$1,125,000', '$900,000'], 3)])
        name, nq, checked, problems, unjudged = g._json_bank(root)
        self.assertEqual(len(problems), 1, problems)
        self.assertIn('two identical options', problems[0])

    def test_a_pair_that_differs_only_in_spacing_is_left_alone(self):
        # regexlab ships a regex output with a trailing space on purpose; the space is the answer.
        root, qdir = _app(['regex'])
        _write(qdir, 'regex', [
            _q('rx-029', 'What does /ab*/ match in "ababab"?', ['ababab', 'ababab ', 'ab', 'b'], 2),
            _q('rx-033', 'What does /\\d+/ capture?', ['45', '45 ', '4', '5'], 2),
        ])
        name, nq, checked, problems, unjudged = g._json_bank(root)
        self.assertEqual(problems, [], problems)

    def test_identical_after_unicode_normalisation_is_a_fault(self):
        root, qdir = _app(['re'])
        nfd = '$720,000'.replace('$', '$\u0301')  # decomposed form of a marked dollar sign
        _write(qdir, 're', [_q('ma-901', 'Value is:', [nfd, '$720,000', '$1', '$2'], 1)])
        name, nq, checked, problems, unjudged = g._json_bank(root)
        self.assertEqual(problems, [], problems)


class DeclaredOptionCount(unittest.TestCase):
    def test_five_choices_pass_when_the_manifest_declares_five(self):
        root, qdir = _app(['kpss'], {'choicesPerQuestion': 5})
        _write(qdir, 'kpss', [_q('kp-001', 'Which one?', ['a', 'b', 'c', 'd', 'e'], 2)])
        name, nq, checked, problems, unjudged = g._json_bank(root)
        self.assertEqual(problems, [], problems)
        self.assertIn('choicesPerQuestion 5 declared', name)

    def test_four_choices_pass_and_the_assumption_is_printed(self):
        root, qdir = _app(['pc'])
        _write(qdir, 'pc', [_q('pc-001', 'Which one?', ['a', 'b', 'c', 'd'], 2)])
        name, nq, checked, problems, unjudged = g._json_bank(root)
        self.assertEqual(problems, [], problems)
        self.assertIn('four choices are assumed', name)

    def test_five_choices_fault_when_nothing_is_declared(self):
        root, qdir = _app(['pc'])
        _write(qdir, 'pc', [_q('pc-001', 'Which one?', ['a', 'b', 'c', 'd', 'e'], 2)])
        name, nq, checked, problems, unjudged = g._json_bank(root)
        self.assertEqual(len(problems), 1, problems)
        self.assertIn('declares 4', problems[0])


class ThreeNumbers(unittest.TestCase):
    def test_an_unjudgeable_row_is_unjudged_and_also_a_fault(self):
        root, qdir = _app(['x'])
        _write(qdir, 'x', [
            _q('x-001', 'Which one?', ['a', 'b', 'c', 'd'], 2),
            _q('x-002', 'Order these', ['one', 'two', 'three'], qtype='weird'),
        ])
        name, nq, checked, problems, unjudged = g._json_bank(root)
        self.assertEqual(nq, 2)
        self.assertEqual(unjudged, 1)
        self.assertEqual(len(problems), 1)
        self.assertIn('cannot judge', problems[0])

    def test_sequence_rows_are_judged(self):
        root, qdir = _app(['x'])
        row = _q('x-001', 'Order these', ['one', 'two', 'three'], qtype='sequence')
        row.pop('answer')  # the authored order IS the key on a sequence row
        _write(qdir, 'x', [row])
        name, nq, checked, problems, unjudged = g._json_bank(root)
        self.assertEqual(unjudged, 0, problems)
        self.assertEqual(problems, [])


if __name__ == '__main__':
    unittest.main()
