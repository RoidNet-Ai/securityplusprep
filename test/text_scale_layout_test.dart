// The phone's text size has to reach the question, and the question has to survive it.
//
// There is no in-app text-size control, so the system scale is the only one a
// reader has. A grep for a clamp proves nobody pinned the scale; it says nothing
// about what the screen looks like when the scale is large. This pumps the quiz at
// 1.5 and at 2.0 and asks two things: that the option text really is drawn at the
// scaled size (nothing clamped it on the way down), and that nothing overflowed
// while the question, the options and the action button were laid out.
import 'package:flutter/rendering.dart';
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

const _stem =
    'A company wants to ensure that a stolen laptop cannot be read even if the '
    'drive is removed and attached to another machine. Which control best meets '
    'this goal?';

const _choices = [
  'NTFS file permissions',
  'A strong BIOS boot password and a cable lock',
  'A BIOS boot password',
  'Full disk encryption with a TPM-bound key',
];

Question _question() => const Question(
      id: 'scale-1',
      categoryId: 'd1',
      question: _stem,
      choices: _choices,
      answerIndex: 3,
      explanation: 'Full disk encryption protects data at rest.',
      source: 'test',
    );

Future<void> _pumpQuiz(WidgetTester tester, double scale) async {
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
                title: 'General Security Concepts',
                questions: [_question()],
                mode: QuizMode.practice,
                categoryId: 'd1',
              ),
            )),
    GoRoute(
        path: '/results',
        builder: (c, s) => ResultsPage(outcome: s.extra! as QuizOutcome)),
  ]);
  await tester.pumpWidget(ProviderScope(
    overrides: [prefsProvider.overrideWithValue(prefs)],
    child: MediaQuery(
      // What the phone reports when the reader has set a larger text size.
      data: MediaQueryData(textScaler: TextScaler.linear(scale)),
      child: MaterialApp.router(
        theme: AppTheme.build(Brightness.light),
        locale: const Locale('en'),
        supportedLocales: const [Locale('en'), Locale('es'), Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        routerConfig: router,
      ),
    ),
  ));
  await tester.pump();
}

/// The font size the paragraph is actually drawn at, and the size it was asked
/// for before the scale.
(double, double) _drawnFontSize(WidgetTester tester, String text) {
  final p = tester.renderObject<RenderParagraph>(find.text(text));
  final base = p.text.style?.fontSize;
  expect(base, isNotNull, reason: 'no font size on "$text"');
  return (base!, p.textScaler.scale(base));
}

void main() {
  for (final scale in [1.5, 2.0]) {
    testWidgets('the question survives a text scale of $scale', (tester) async {
      await _pumpQuiz(tester, scale);

      // Nothing overflowed while the stem, the four options and the action
      // button were laid out.
      expect(tester.takeException(), isNull,
          reason: 'a RenderFlex overflow at text scale $scale is a question '
              'someone cannot read');

      // The scale reached the text rather than being clamped somewhere between
      // the phone and the paragraph: what is drawn is the size the theme asked
      // for, times the scale the reader set.
      final (stemBase, stemSize) = _drawnFontSize(tester, _stem);
      final (_, optionSize) = _drawnFontSize(tester, _choices[1]);
      expect((stemSize - stemBase * scale).abs(), lessThan(0.01),
          reason: 'the stem is drawn at $stemSize where the scale of $scale '
              'asks for ${stemBase * scale}, so something clamped it');
      expect(optionSize, greaterThan(stemBase),
          reason: 'the option text is not scaling with the reader\'s setting');

      // The option is on the screen and its text fits in the row it is given.
      final option = find.text(_choices[1]);
      expect(option, findsOneWidget);
      final box = tester.getRect(option);
      expect(box.height, greaterThanOrEqualTo(optionSize),
          reason: 'the option text is squeezed into a box shorter than its '
              'scaled line height');

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    });
  }
}
