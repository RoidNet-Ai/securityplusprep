// A template clone is the same question with different numbers: the risk formula
// asked five times, the subnetting question with new figures. A reader scrolling
// the bank meets it as repetition, and the near-duplicate measure in
// tool/dup_measure.dart cannot see it, because the words differ by the digits.
//
// This gate masks every number, groups the stems that become identical, and fails
// on any group that is not in tool/dup_masked_baseline.txt. The baseline holds the
// groups already in the bank, so the gate reports a NEW clone rather than failing
// on the past. Adding a line to the baseline is a deliberate act that shows up in
// a diff, which is the point.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../tool/dup_measure.dart' show maskedStem;

/// The singles in the bank, with the stem each one asks.
Map<String, List<String>> _groups() {
  final groups = <String, List<String>>{};
  for (final f in Directory('assets/questions').listSync()) {
    if (f is! File || !f.path.endsWith('.json')) continue;
    if (f.path.endsWith('manifest.json')) continue;
    final doc = jsonDecode(f.readAsStringSync()) as Map;
    for (final raw in doc['questions'] as List) {
      final q = Map<String, dynamic>.from(raw as Map);
      // Sequence items are ordered choices and match items are pairs; neither
      // asks a stem with one answer, so neither can be a clone of a single.
      if (q['choices'] is! List || q['answer'] is! int) continue;
      groups.putIfAbsent(maskedStem(q['q'] as String), () => []).add(q['id'] as String);
    }
  }
  return groups;
}

Set<String> _baseline() {
  final file = File('tool/dup_masked_baseline.txt');
  expect(file.existsSync(), isTrue,
      reason: 'the baseline is what keeps this gate from failing on the clones '
          'already in the bank; without it the gate cannot tell old from new');
  return {
    for (final line in file.readAsLinesSync())
      if (line.trim().isNotEmpty && !line.startsWith('#'))
        (line.split(',').map((s) => s.trim()).toList()..sort()).join(',')
  };
}

void main() {
  test('no new question repeats an existing stem with only the numbers changed', () {
    final groups = _groups();
    expect(groups.length, greaterThan(1000),
        reason: 'the bank did not load, so this gate would pass over nothing');

    final known = _baseline();
    expect(known, isNotEmpty,
        reason: 'an empty baseline means every clone counts as new, which would '
            'fail on the bank as it stands');

    final clones = <String>[];
    for (final entry in groups.entries) {
      if (entry.value.length < 2) continue;
      final key = (List<String>.from(entry.value)..sort()).join(',');
      if (!known.contains(key)) {
        clones.add('$key  <- "${entry.key}"');
      }
    }
    expect(clones, isEmpty,
        reason: 'these stems are the same question with different numbers. Either '
            'drop the duplicate or add the group to tool/dup_masked_baseline.txt '
            'as a deliberate act:\n${clones.join('\n')}');
  });
}
