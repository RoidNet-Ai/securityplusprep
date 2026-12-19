// Guards store copy and screenshot fixtures against drifting from the bank.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:securityplusprep/core/config/app_config.dart';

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
    expect(
      f.existsSync(),
      isTrue,
      reason:
          'the manifest lists category $id but the bank file is missing, '
          'so this section was silently skipped',
    );
    final qs = _json(f.path)['questions'] as List<dynamic>;
    if (qs.length < 10) continue;
    total += qs.length;
    sections += 1;
    titles.add(c['title'] as String);
    for (final q in qs) {
      final m = q as Map<String, dynamic>;
      buf.write(
        '${m['q']} ${(m['choices'] as List? ?? const []).join(' ')} ${m['explanation']}\n',
      );
    }
  }
  return (
    total: total,
    sections: sections,
    titles: titles,
    text: buf.toString().toLowerCase(),
  );
}

void main() {
  const words = {
    'three': 3,
    'four': 4,
    'five': 5,
    'six': 6,
    'seven': 7,
    'eight': 8,
    'nine': 9,
    'ten': 10,
  };

  test('store text question and section counts match the bank', () {
    final bank = _visibleBank();
    expect(
      Directory('fastlane/metadata').existsSync(),
      isTrue,
      reason:
          'the store metadata folder moved; this guard is looking at '
          'nothing and would pass over an empty subject',
    );
    final files = Directory('fastlane/metadata')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.contains('en-US') && f.path.endsWith('.txt'));
    for (final f in files) {
      final text = f.readAsStringSync();
      // Any "N questions" claim, with or without a thousands comma, must be
      // the real bank size. Catches stale counts in every phrasing.
      for (final m in RegExp(
        r'(\d[\d,]*)\+? (?:original |practice |sourced )*questions',
      ).allMatches(text)) {
        // "100 questions per section" is the free tier, not the bank size.
        if (text.substring(m.end).startsWith(' per section')) continue;
        // "SY0-801 practice questions" is the exam code, not a count.
        if (text.substring(0, m.start).endsWith('SY0-')) continue;
        expect(
          int.parse(m.group(1)!.replaceAll(',', '')),
          bank.total,
          reason: '${f.path}: stale question count',
        );
      }
      for (final m in RegExp(
        r'questions across (\w+) sections',
      ).allMatches(text)) {
        expect(words[m.group(1)], bank.sections, reason: f.path);
      }
      // The app covers Security+ SY0-801 only: no old exam code, no A+.
      expect(
        text.contains('SY0-701') || text.contains('sy0-701'),
        isFalse,
        reason: '${f.path}: old exam code',
      );
      expect(
        RegExp(r'\bA\+|220-11').hasMatch(text),
        isFalse,
        reason: '${f.path}: A+ is not in this app',
      );
    }
  });

  test('listing mentions ads only when the app can show them', () {
    // Read the flag itself, not its spelling: AppConfig.adsEnabled is a getter
    // over AdConfig.isConfigured, so a text match over the source can no longer
    // see whether ads are on.
    final adsOn = AppConfig.adsEnabled;
    expect(
      Directory('fastlane/metadata').existsSync(),
      isTrue,
      reason:
          'the store metadata folder moved; this guard is looking at '
          'nothing and would pass over an empty subject',
    );
    for (final f
        in Directory('fastlane/metadata')
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.txt'))) {
      final text = f.readAsStringSync().toLowerCase();
      if (text.contains('contains ads') || text.contains('banner ads')) {
        expect(
          adsOn,
          isTrue,
          reason: '${f.path}: ads claimed but adsEnabled is false',
        );
      }
    }
  });

  test('package and reminder copy do not carry the HESI template text', () {
    expect(
      File('pubspec.yaml').readAsStringSync(),
      isNot(contains('HESI A2 Prep')),
    );
    expect(
      File('lib/core/reminders/reminders.dart').readAsStringSync(),
      isNot(contains('HESI A2 Prep')),
    );
  });

  test(
    'screenshot fixtures use real category titles and a search that hits',
    () {
      final bank = _visibleBank();
      final src = File('test/screenshot_test.dart').readAsStringSync();
      for (final m in RegExp(r"title: '([^']*)'").allMatches(src)) {
        expect(bank.titles, contains(m.group(1)), reason: 'screenshot title');
      }
      final term = RegExp(r"enterText\(find\.byType\(TextField\), '([^']*)'")
          .firstMatch(src)
          ?.group(1);
      if (term != null) {
        expect(
          bank.text,
          contains(term.toLowerCase()),
          reason: 'search term has hits',
        );
      }
    },
  );
}
