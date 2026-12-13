// One agreed Arabic rendering per security term. The glossary lives in
// tool/arabic_glossary.json; entries marked strict fail the build when a
// variant appears in the bank, the rest are reported and a human decides.
// Why this exists: a 40-item random sample found one drift, and a topic scan
// on the same bank found six loosened items on one topic. Averages hide
// clusters; a glossary is what stops a cluster coming back.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final glossary = json.decode(
      File('tool/arabic_glossary.json').readAsStringSync()) as Map<String, dynamic>;
  final bank = json.decode(
          File('assets/questions/i18n/ar.json').readAsStringSync())
      as Map<String, dynamic>;
  final entries = (glossary['entries'] as List<dynamic>).cast<Map<String, dynamic>>();

  test('every strict term uses its one agreed rendering', () {
    final strict = entries.where((e) => e['strict'] == true);
    expect(strict, isNotEmpty,
        reason: 'the glossary is the subject of this test; no strict term would pass it');
    final offenders = <String>[];
    for (final e in strict) {
      for (final variant in (e['variants'] as List<dynamic>).cast<String>()) {
        for (final item in bank.entries) {
          if ((item.value as String).contains(variant)) {
            offenders.add('${item.key}: "${e['en']}" written as "$variant"');
          }
        }
      }
    }
    expect(offenders, isEmpty,
        reason: 'non-canonical terminology: ${offenders.take(6).join(' | ')}');
  });

  test('the canonical rendering is the one actually used', () {
    for (final e in entries.where((e) => e['strict'] == true)) {
      final canon = e['canonical'] as String;
      final used = bank.values.where((v) => (v as String).contains(canon)).length;
      expect(used, greaterThan(0),
          reason: 'the bank never uses "$canon" for "${e['en']}", so the '
              'glossary and the bank disagree about the term');
    }
  });
}
