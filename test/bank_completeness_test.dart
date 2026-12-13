// The listing promises explanations, and the app's disclaimer promises that every
// question shows its domain reference. Both are claims about the bank, and nothing
// read them: an item could ship with an empty explanation or no source and every
// test would stay green while the store copy was wrong.
//
// This reads every row and checks what the copy claims, plus the pass mark the app
// judges a mock against, which is quoted from the published exam.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:securityplusprep/core/config/app_config.dart';

Set<String> _categoryIds() {
  final manifest = jsonDecode(
      File('assets/questions/manifest.json').readAsStringSync()) as Map;
  return {
    for (final c in manifest['categories'] as List)
      (Map<String, dynamic>.from(c as Map))['id'] as String
  };
}

void main() {
  test('every question carries the explanation and reference the copy promises',
      () {
    final domains = _categoryIds();
    expect(domains, isNotEmpty, reason: 'the manifest listed no categories');

    final noExplanation = <String>[];
    final noSource = <String>[];
    final badDomain = <String>[];
    final badAnswer = <String>[];
    var rows = 0;
    for (final f in Directory('assets/questions').listSync()) {
      if (f is! File || !f.path.endsWith('.json')) continue;
      if (f.path.endsWith('manifest.json')) continue;
      // The loader finds a category's questions at assets/questions/<id>.json, so
      // the file name is the category the app will show. It has to be one the
      // manifest knows, or the questions are unreachable.
      final fileCategory = f.uri.pathSegments.last.replaceAll('.json', '');
      final doc = jsonDecode(f.readAsStringSync()) as Map;
      for (final raw in doc['questions'] as List) {
        final q = Map<String, dynamic>.from(raw as Map);
        final id = q['id'] as String;
        rows++;
        if (!domains.contains(fileCategory)) badDomain.add('$id in $fileCategory');
        if ((q['explanation'] as String? ?? '').trim().isEmpty) {
          noExplanation.add(id);
        }
        if ((q['source'] as String? ?? '').trim().isEmpty) noSource.add(id);
        // Where an item also states its domain, it must agree with where it sits.
        final dom = q['dom'] as String?;
        if (dom != null && dom != fileCategory) {
          badDomain.add('$id says $dom but sits in $fileCategory');
        }
        // Sequence items are ordered choices and match items are pairs; a single
        // is a choice list with one answer. Each is judged on what it contains.
        final type = q['type'] as String?;
        if (type == 'match') {
          final pairs = (q['pairs'] as List?) ?? const [];
          if (pairs.length < 2) {
            badAnswer.add('$id (match) has ${pairs.length} pairs');
          }
        } else if (type == 'sequence') {
          final choices = (q['choices'] as List?) ?? const [];
          if (choices.length < 2) {
            badAnswer.add('$id (sequence) has ${choices.length} choices');
          }
        } else {
          final choices = (q['choices'] as List?) ?? const [];
          final answer = q['answer'] as int?;
          if (choices.length < 2 ||
              answer == null ||
              answer < 0 ||
              answer >= choices.length) {
            badAnswer.add(id);
          }
        }
      }
    }
    expect(rows, greaterThan(1000),
        reason: 'the bank did not load, so this check would pass over nothing');
    expect(noExplanation, isEmpty,
        reason: 'the listing promises an explanation for every question: '
            '$noExplanation');
    expect(noSource, isEmpty,
        reason: 'these questions carry no source line: $noSource');
    expect(badDomain, isEmpty,
        reason: 'the disclaimer says every question shows its domain reference, '
            'so every item must sit under a category the manifest knows and any '
            'stated domain must match it: $badDomain');
    expect(badAnswer, isEmpty,
        reason: 'these questions have no answerable choice: $badAnswer');
  });

  test('the pass mark matches the published scaled score', () {
    // SY0-801 passes at 750 on a 900-point scaled score, which is 0.83 of the
    // questions. The constant and the comment citing the score have to move
    // together, and this is what makes them.
    expect((AppConfig.passScore - 0.83).abs(), lessThan(0.005),
        reason: 'passScore is ${AppConfig.passScore}, but the published pass is '
            '750/900 = 0.83');
  });
}
