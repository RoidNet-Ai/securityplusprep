// Guards store copy and screenshot fixtures against drifting from the bank.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _json(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

/// Mirrors QuestionRepository: manifest categories with enough questions.
({int total, int sections, List<String> titles, String text}) _visibleBank() {
  final manifest = _json('assets/questions/manifest.json');
  var total = 0;
  var sections = 0;
  final titles = <String>[];
  final buf = StringBuffer();
  for (final c in manifest['categories'] as List<dynamic>) {
    final id = (c as Map<String, dynamic>)['id'] as String;
    final f = File('assets/questions/$id.json');
    if (!f.existsSync()) continue;
    final qs = _json(f.path)['questions'] as List<dynamic>;
    if (qs.length < 10) continue;
    total += qs.length;
    sections += 1;
    titles.add(c['title'] as String);
    for (final q in qs) {
      final m = q as Map<String, dynamic>;
      buf.write('${m['q']} ${(m['choices'] as List? ?? const []).join(' ')} ${m['explanation']}\n');
    }
  }
  return (total: total, sections: sections, titles: titles, text: buf.toString().toLowerCase());
}

void main() {
  const words = {
    'three': 3, 'four': 4, 'five': 5, 'six': 6, 'seven': 7,
    'eight': 8, 'nine': 9, 'ten': 10,
  };

  test('store text question and section counts match the bank', () {
    final bank = _visibleBank();
    if (!Directory('fastlane/metadata').existsSync()) return;
    final files = Directory('fastlane/metadata')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.contains('en-US') && f.path.endsWith('.txt'));
    for (final f in files) {
      final text = f.readAsStringSync();
      for (final m in RegExp(r'(\d+) (?:original |practice |sourced )*questions across (\w+) sections')
          .allMatches(text)) {
        expect(int.parse(m.group(1)!), bank.total, reason: f.path);
        expect(words[m.group(2)], bank.sections, reason: f.path);
      }
    }
  });

  test('package and reminder copy do not carry the HESI template text', () {
    expect(File('pubspec.yaml').readAsStringSync(), isNot(contains('HESI A2 Prep')));
    expect(File('lib/core/reminders/reminders.dart').readAsStringSync(),
        isNot(contains('HESI A2 Prep')));
  });

  test('screenshot fixtures use real category titles and a search that hits', () {
    final bank = _visibleBank();
    final src = File('test/screenshot_test.dart').readAsStringSync();
    for (final m in RegExp(r"title: '([^']*)'").allMatches(src)) {
      expect(bank.titles, contains(m.group(1)), reason: 'screenshot title');
    }
    final term = RegExp(r"enterText\(find\.byType\(TextField\), '([^']*)'")
        .firstMatch(src)
        ?.group(1);
    if (term != null) {
      expect(bank.text, contains(term.toLowerCase()), reason: 'search term has hits');
    }
  });
}
