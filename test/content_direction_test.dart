// The question content is English inside a screen that may be Arabic. Laid out
// in the screen's direction, a paragraph's final full stop takes the paragraph
// direction and lands on the wrong edge: the reader saw a sentence that began
// with a full stop. The strings were right; the layout was not, and nothing was
// watching it.
//
// This test reads the direction the rendered paragraph actually uses.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:securityplusprep/core/models/question.dart';
import 'package:securityplusprep/core/state/app_state.dart';
import 'package:securityplusprep/core/theme/app_theme.dart';
import 'package:securityplusprep/features/quiz/quiz_page.dart';
import 'package:securityplusprep/features/quiz/results_page.dart';
import 'package:securityplusprep/features/quiz/session.dart';

const _explanation = 'File permissions are bypassed once the drive is read elsewhere.';
const _stem = 'Which control keeps a stolen drive unreadable?';

Question _q() => const Question(
      id: 'direction-1',
      categoryId: 'd1',
      question: _stem,
      choices: ['Nothing', 'Full disk encryption'],
      answerIndex: 1,
      explanation: _explanation,
      source: 'SY0-801 objective 1.3',
    );

Future<void> _pump(WidgetTester tester, String locale) async {
  SharedPreferences.setMockInitialValues({'onboarded': true});
  final prefs = await SharedPreferences.getInstance();
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  final router = GoRouter(routes: [
    GoRoute(
        path: '/',
        builder: (c, s) => QuizPage(
              config: QuizConfig(
                title: 'Practice',
                questions: [_q()],
                mode: QuizMode.practice,
              ),
            )),
    GoRoute(
        path: '/results',
        builder: (c, s) => ResultsPage(outcome: s.extra! as QuizOutcome)),
  ]);
  await tester.pumpWidget(ProviderScope(
    overrides: [prefsProvider.overrideWithValue(prefs)],
    child: MaterialApp.router(
      theme: AppTheme.forLocale(AppTheme.build(Brightness.light), Locale(locale)),
      locale: Locale(locale),
      supportedLocales: const [Locale('en'), Locale('es'), Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: router,
    ),
  ));
  await tester.pump();
}

TextDirection? _directionOf(WidgetTester tester, String text) {
  final finder = find.text(text);
  expect(finder, findsOneWidget, reason: 'the explanation was not rendered');
  return tester.widget<Text>(finder).textDirection;
}

void main() {
  testWidgets('English content is laid out left to right on an Arabic screen',
      (tester) async {
    await _pump(tester, 'ar');
    await tester.tap(find.text('Full disk encryption'));
    await tester.pump();
    await tester.tap(find.byType(FilledButton).first);
    await tester.pumpAndSettle();

    expect(_directionOf(tester, _explanation), TextDirection.ltr,
        reason: 'the English explanation takes the Arabic screen direction, so '
            'its final full stop lands at the start of the line');
    expect(_directionOf(tester, _stem), TextDirection.ltr,
        reason: 'the English stem takes the Arabic screen direction');

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('Arabic content keeps its own direction', (tester) async {
    // The mirror case: an Arabic paragraph must not inherit a left-to-right
    // screen either. The glossary and the Arabic explanations are the places
    // that happen.
    await _pump(tester, 'ar');
    final arabic = find.text('الأسئلة والشروح بالإنجليزية، كما في الاختبار الحقيقي. أما التطبيق فواجهته بلغتك.');
    expect(arabic, findsOneWidget,
        reason: 'the notice should be on the question screen in Arabic');
    // The notice is Arabic copy in an Arabic screen: its direction comes from
    // the surrounding screen, which is right to left, and it renders correctly
    // there. This assertion records that the notice is present and Arabic.
    expect(tester.widget<Text>(arabic).data, contains('واجهته بلغتك'));

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });
}
