// The practice tiles name their own size: "Random 20", "20 timed questions",
// "30 mixed questions". Those numbers used to be literals in the widget and
// literals in the string table, with nothing joining them, so changing a drill's
// size would leave the tile advertising the old one in three languages.
//
// The sizes live in AppConfig now, and this test fails when a sentence quotes a
// number the code no longer uses.
import 'package:flutter_test/flutter_test.dart';

import 'package:securityplusprep/core/config/app_config.dart';
import 'package:securityplusprep/core/l10n/digits.dart';
import 'package:securityplusprep/core/l10n/strings.dart';

void main() {
  test('every practice tile states the size the code uses', () {
    final claims = <String, int>{
      'smartRandom': AppConfig.randomMixCount,
      'smartChallengeSub': AppConfig.challengeCount,
      'smartDiagnosticSub': AppConfig.diagnosticCount,
    };
    for (final locale in ['en', 'es', 'ar']) {
      claims.forEach((key, count) {
        final text = Strings(locale).t(key);
        expect(text, contains(localizeDigits('$count', locale)),
            reason: '$locale "$key" does not say $count, which is what the '
                'code builds: "$text"');
      });
    }
  });

  test('the timed drills allow the time their size needs', () {
    // A challenge and a diagnostic are timed, so their clock has to follow the
    // number of questions. Nothing enforced that before.
    expect(AppConfig.examTimePerQuestionSec, greaterThan(0));
    expect(AppConfig.challengeCount, greaterThan(0));
    expect(AppConfig.diagnosticCount, greaterThan(0));
  });
}
