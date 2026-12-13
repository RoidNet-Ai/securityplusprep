// A question bank that asks the same question twice looks padded, and a buyer who
// notices one pair stops trusting the rest. This gate fails when a template family
// grows past two items: the same stem once digits are masked, which is the same
// arithmetic wearing different numbers.
//
// What it does NOT see, recorded here so nobody thinks otherwise: a question
// reworded into different words. The symmetric/asymmetric pair that started this
// work shares almost no wording and would pass this gate. Catching those needs a
// reading, and docs/duplicate-audit.md says so.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The stem with every number replaced, so template clones collapse onto one key.
String maskedStem(String stem) => stem
    .toLowerCase()
    .replaceAll('-', ' ')
    .replaceAll("'", ' ')
    .replaceAll(RegExp(r'\d[\d,.]*\d|\d'), '#')
    .replaceAll(RegExp(r'[^a-z#\s]'), ' ')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

/// Families with more than two members, from a list of (id, stem) pairs. Split
/// out so the rule itself can be tested without editing the bank.
Map<String, List<String>> overfullFamilies(List<(String, String)> rows) {
  final families = <String, List<String>>{};
  for (final (id, stem) in rows) {
    (families[maskedStem(stem)] ??= <String>[]).add(id);
  }
  return {
    for (final e in families.entries)
      if (e.value.length > 2) e.key: e.value
  };
}

void main() {
  test('a new family arriving with three members is caught', () {
    // The gate counts families across the whole bank, so a family written for the
    // first time with three members in one commit fails exactly like an old one
    // that grew. This proves the rule fires on that shape, which is the case the
    // next person to write questions will hit.
    final rows = <(String, String)>[
      ('new-1', 'A server has an MTBF of 100 hours and an MTTR of 4 hours. What is its availability?'),
      ('new-2', 'A server has an MTBF of 500 hours and an MTTR of 9 hours. What is its availability?'),
      ('new-3', 'A server has an MTBF of 900 hours and an MTTR of 1 hours. What is its availability?'),
      ('ok-1', 'Which port does LDAPS use?'),
      ('ok-2', 'Which port does LDAPS over TLS use?'),
    ];
    final over = overfullFamilies(rows);
    expect(over, isNotEmpty,
        reason: 'three new stems with only their numbers changed must fail');
    expect(over.values.first, ['new-1', 'new-2', 'new-3']);
  });

  test('two members of a family are allowed', () {
    final rows = <(String, String)>[
      ('a', 'A server has an MTBF of 100 hours and an MTTR of 4 hours. What is its availability?'),
      ('b', 'A server has an MTBF of 500 hours and an MTTR of 9 hours. What is its availability?'),
    ];
    expect(overfullFamilies(rows), isEmpty);
  });

  test('no template family holds more than two questions', () {
    final families = <String, List<String>>{};
    for (final file in Directory('assets/questions').listSync()) {
      if (file is! File || !file.path.endsWith('.json')) continue;
      if (file.path.endsWith('manifest.json')) continue;
      final data = jsonDecode(file.readAsStringSync());
      final rows = data is List ? data : (data as Map)['questions'] as List;
      for (final row in rows.cast<Map<String, dynamic>>()) {
        final key = maskedStem(row['q'] as String);
        (families[key] ??= <String>[]).add(row['id'] as String);
      }
    }

    final over = families.entries.where((e) => e.value.length > 2).toList();
    expect(over, isEmpty,
        reason: 'these stems are the same question with different numbers, and '
            'each family may keep two:\n${over.map((e) => '  ${e.value.join(', ')}').join('\n')}');
  });
}
