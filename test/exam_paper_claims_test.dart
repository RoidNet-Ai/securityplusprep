// The exam screen makes claims about the real CompTIA paper: up to 90
// questions, 90 minutes, five domains. The sentence that says so is typed into
// the string table in three languages, and nothing tied those numbers to the
// constants the app builds the paper from, so the app could describe a paper it
// no longer builds and every test would stay green.
//
// This test reads the constants, the manifest and the string table and fails
// when they disagree, in the digits each language writes.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:securityplusprep/core/config/app_config.dart';
import 'package:securityplusprep/core/l10n/digits.dart';
import 'package:securityplusprep/core/l10n/strings.dart';

/// How each language spells the number of domains in the note. Arabic writes
/// the count as a word with the article, so a digit check cannot see it. If a
/// domain is added or removed, this map is what has to be updated along with
/// the three sentences, and the failure says so.
const Map<int, Map<String, String>> _domainWords = {
  5: {'en': 'five', 'es': 'cinco', 'ar': 'الخمسة'},
};

void main() {
  test('the published-paper note states the numbers the app builds', () {
    final minutes = AppConfig.fullMockDurationSec ~/ 60;
    for (final locale in ['en', 'es', 'ar']) {
      final note = Strings(locale).t('examFullMockNote');
      String d(int n) => localizeDigits('$n', locale);
      expect(note, contains(d(AppConfig.fullMockQuestionCount)),
          reason: '$locale note does not say '
              '${AppConfig.fullMockQuestionCount} questions');
      expect(note, contains(d(minutes)),
          reason: '$locale note does not say $minutes minutes');
    }
  });

  test('the note names as many domains as the bank has', () {
    final manifest = jsonDecode(
        File('assets/questions/manifest.json').readAsStringSync()) as Map;
    final domains = (manifest['categories'] as List).length;
    expect(domains, AppConfig.domainWeights.length,
        reason: 'the manifest has $domains categories and the app weights '
            '${AppConfig.domainWeights.length} of them');
    final sum = AppConfig.domainWeights.reduce((a, b) => a + b);
    expect(sum, closeTo(1.0, 0.001),
        reason: 'the domain weights no longer add up to the whole paper');

    final words = _domainWords[domains];
    expect(words, isNotNull,
        reason: 'the bank has $domains domains but no language spells that '
            'number in this test: update the three examFullMockNote sentences '
            'and _domainWords together');
    for (final locale in ['en', 'es', 'ar']) {
      expect(Strings(locale).t('examFullMockNote'), contains(words![locale]!),
          reason: '$locale note does not say there are $domains domains');
      // The what-is-new note names the same count, so it drifts the same way.
      expect(Strings(locale).t('whatsNewBody'), contains(words[locale]!),
          reason: '$locale what-is-new note does not say there are $domains '
              'domains');
    }
  });
}
