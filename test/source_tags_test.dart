// Every question source must cite SY0-801 only, and only objectives that
// exist in the official V8 objective list (27 objectives in five domains).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  const valid = {
    '1.1', '1.2', '1.3',
    '2.1', '2.2', '2.3', '2.4', '2.5', '2.6',
    '3.1', '3.2', '3.3', '3.4',
    '4.1', '4.2', '4.3', '4.4', '4.5', '4.6', '4.7', '4.8',
    '5.1', '5.2', '5.3', '5.4', '5.5', '5.6',
  };

  test('question sources cite real SY0-801 objectives and no other exam', () {
    final manifest = jsonDecode(
        File('assets/questions/manifest.json').readAsStringSync()) as Map;
    for (final c in manifest['categories'] as List) {
      final id = (c as Map)['id'] as String;
      final qs = (jsonDecode(File('assets/questions/$id.json').readAsStringSync())
          as Map)['questions'] as List;
      for (final q in qs) {
        final m = q as Map;
        final src = (m['source'] ?? '') as String;
        expect(src.trim(), isNotEmpty, reason: '${m['id']}: empty source');
        expect(RegExp(r'SY0-?7\d\d|220-11|Network\+|\bA\+').hasMatch(src), isFalse,
            reason: '${m['id']}: cites another exam: $src');
        for (final o in RegExp(r'SY0-801 objective (\d\.\d)').allMatches(src)) {
          expect(valid, contains(o.group(1)),
              reason: '${m['id']}: not a V8 objective: $src');
        }
      }
    }
  });
}
