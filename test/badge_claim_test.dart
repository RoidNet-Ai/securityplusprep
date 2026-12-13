// The challenge tile tells the reader how the badge is earned: "Challenge badge
// earned: 90%+ twice". Both numbers were literals in the copy and literals in the
// rule that awards it, so changing the rule would have left the tile describing
// the old one in three languages.
import 'package:flutter_test/flutter_test.dart';

import 'package:securityplusprep/core/config/app_config.dart';
import 'package:securityplusprep/core/l10n/digits.dart';
import 'package:securityplusprep/core/l10n/strings.dart';

/// How each language writes "this many times" for the badge rule.
const Map<int, Map<String, String>> _timesWords = {
  2: {'en': 'twice', 'es': 'dos veces', 'ar': 'مرتين'},
};

void main() {
  test('the badge tile states the rule the code applies', () {
    final times = _timesWords[AppConfig.badgeRuns];
    expect(times, isNotNull,
        reason: 'badgeRuns is ${AppConfig.badgeRuns} and no language in this '
            'test writes that count: update the three smartChallengeBadge '
            'sentences and _timesWords together');
    for (final locale in ['en', 'es', 'ar']) {
      final text = Strings(locale).t('smartChallengeBadge');
      expect(text, contains(localizeDigits('${AppConfig.badgeScorePct}', locale)),
          reason: '$locale badge tile does not state '
              '${AppConfig.badgeScorePct}%: "$text"');
      expect(text, contains(times![locale]!),
          reason: '$locale badge tile does not state that it takes '
              '${AppConfig.badgeRuns}: "$text"');
    }
  });
}
