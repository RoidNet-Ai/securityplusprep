// Regression for a defect class seen in another app in the fleet: a string
// that comes out of a JSON asset was rendered raw, so it never passed the
// digit formatter every other number in the app goes through. Two call sites,
// one missing conversion, and the digits test never caught it because it
// checks the data, not the screen.
//
// The bank tests already assert that a converted explanation carries no Latin
// digits. That is a statement about the data. This is the same assertion about
// the screen: it pumps the widget that renders bank text and reads what the
// user would actually see. If a second render site for bank strings appears
// without the converter, the data test stays green and this one goes red.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:securityplusprep/core/l10n/explanation_text.dart';
import 'package:securityplusprep/core/models/question.dart';

void main() {
  const question = Question(
    id: 'guard-1',
    categoryId: 'guard',
    question: 'Which port does HTTPS use?',
    choices: ['443', '80'],
    answerIndex: 0,
    explanation: 'English fallback mentions 443.',
    source: 'guard test',
  );

  Widget harness(String languageCode, Map<String, String> explanations) {
    return ProviderScope(
      overrides: [
        explanationsProvider(languageCode)
            .overrideWith((ref) => explanations),
      ],
      child: MaterialApp(
        locale: Locale(languageCode),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: const Scaffold(body: ExplanationText(question)),
      ),
    );
  }

  testWidgets('an Arabic explanation from the asset shows Arabic-Indic digits',
      (tester) async {
    await tester.pumpWidget(harness('ar', {
      'guard-1': 'المنفذ 443 مفتوح، والنسبة 83% تقريبًا.',
    }));
    await tester.pumpAndSettle();

    expect(find.text('المنفذ ٤٤٣ مفتوح، والنسبة ٨٣٪ تقريبًا.'), findsOneWidget,
        reason: 'the asset string must be converted where it is rendered, '
            'not only where it is stored');
    expect(find.textContaining('443'), findsNothing,
        reason: 'a Latin digit reached the screen inside an Arabic sentence');
  });

  testWidgets('the English fallback keeps Latin digits', (tester) async {
    await tester.pumpWidget(harness('en', const {}));
    await tester.pumpAndSettle();

    expect(find.text('English fallback mentions 443.'), findsOneWidget,
        reason: 'English must not be converted');
  });
}
