// The paywall tells the user what the free tier allows: "Free keeps core
// practice and one mock exam a day." That "one" is a word in three languages,
// while the limit the code enforces is AppConfig.freeMocksPerDay. Nothing joined
// them, so raising the limit would leave the paywall promising the old one.
//
// This test fails when the constant stops matching the number the sentences name,
// and when the limit stops being enforced from that constant.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:securityplusprep/core/billing/billing.dart';
import 'package:securityplusprep/core/config/app_config.dart';
import 'package:securityplusprep/core/l10n/strings.dart';

/// How each language writes the free-mock count in the paywall sentence. If the
/// limit changes, this map and the three sentences change together, and the
/// failure says so.
const Map<int, Map<String, String>> _countWords = {
  1: {'en': 'one mock exam a day', 'es': 'un examen de práctica al día', 'ar': 'واحد'},
};

void main() {
  test('the paywall names the free-mock limit the code enforces', () {
    final words = _countWords[AppConfig.freeMocksPerDay];
    expect(words, isNotNull,
        reason: 'freeMocksPerDay is ${AppConfig.freeMocksPerDay} and no '
            'language in this test writes that number: update the three '
            'paywallSub sentences and _countWords together');
    for (final locale in ['en', 'es', 'ar']) {
      final text = Strings(locale).t('paywallSub');
      expect(text, contains(words![locale]!),
          reason: '$locale paywall does not state the free limit of '
              '${AppConfig.freeMocksPerDay}: "$text"');
    }
  });

  test('the free limit is enforced from the constant, not a literal', () {
    final src = File('lib/features/quiz/quiz_page.dart').readAsStringSync();
    expect(src.contains('AppConfig.freeMocksPerDay'), isTrue,
        reason: 'the quiz page no longer reads AppConfig.freeMocksPerDay, so the '
            'paywall sentence and the enforced limit can drift apart');
  });

  test('the read-aloud bullet names a capability the gate enforces', () {
    // The fourth bullet claims read aloud. That is only a fair claim if a free
    // user is actually stopped there, so this holds the three sentences to the
    // gate in lib/core/tts/read_aloud.dart and to the rule that decides it.
    final gating = BillingState(configured: true);
    expect(gating.gating, isTrue,
        reason: 'a configured store with no entitlement has to gate');
    expect(gating.copyWith(pro: true).gating, isFalse,
        reason: 'a pro user must not meet the paywall');
    expect(const BillingState().gating, isTrue,
        reason: 'fail-closed: a build with no store key keeps paid content '
            'locked, so the bullet sells a wall that is really there');

    final readAloud = File('lib/core/tts/read_aloud.dart').readAsStringSync();
    expect(readAloud.contains('billing.gating'), isTrue,
        reason: 'read aloud no longer consults the gate, so the bullet claims a '
            'benefit nothing enforces');

    for (final locale in ['en', 'es', 'ar']) {
      final text = Strings(locale).t('paywallB4');
      expect(text.trim(), isNotEmpty, reason: '$locale paywallB4 is empty');
    }
    expect(Strings('en').t('paywallB4').toLowerCase(), contains('read aloud'));
    expect(Strings('es').t('paywallB4').toLowerCase(), contains('voz alta'));
    expect(Strings('ar').t('paywallB4'), contains('صوتية'));
  });
}
