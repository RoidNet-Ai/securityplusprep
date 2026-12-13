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

void main() {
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
