// The reading area of a question must start at the top. It used to centre its
// content in the available height, which left roughly a fifth of the screen
// empty above a one-line question: on a store frame that reads as a missing
// question rather than as space. The action button is pinned below the scroll
// area, so nothing needed the centring.
//
// This is a layout assertion, not a pixel comparison: it reads where the stem
// sits and fails if it drifts back towards the middle.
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

const _stem = 'Which inventory lists the components inside a piece of software?';

Question _short() => const Question(
      id: 'layout-1',
      categoryId: 'd1',
      question: _stem,
      choices: ['Software bill of materials', 'Data flow diagram'],
      answerIndex: 0,
      explanation: 'x',
      source: 'test',
    );

void main() {
  testWidgets('a short question starts at the top of the reading area',
      (tester) async {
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
                  title: 'Full-length mock',
                  questions: [_short()],
                  mode: QuizMode.exam,
                ),
              )),
      GoRoute(
          path: '/results',
          builder: (c, s) => ResultsPage(outcome: s.extra! as QuizOutcome)),
    ]);
    await tester.pumpWidget(ProviderScope(
      overrides: [prefsProvider.overrideWithValue(prefs)],
      child: MaterialApp.router(
        theme: AppTheme.build(Brightness.light),
        locale: const Locale('en'),
        supportedLocales: const [Locale('en'), Locale('es'), Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        routerConfig: router,
      ),
    ));
    await tester.pump();

    final screenHeight = tester.view.physicalSize.height /
        tester.view.devicePixelRatio;
    final stemTop = tester.getTopLeft(find.text(_stem)).dy;
    final firstOptionTop =
        tester.getTopLeft(find.text('Software bill of materials')).dy;

    expect(stemTop, lessThan(screenHeight * 0.25),
        reason: 'the stem sits ${stemTop.round()}px down a '
            '${screenHeight.round()}px screen, so the reading area is centring '
            'its content again');
    expect(stemTop, lessThan(firstOptionTop),
        reason: 'the options must sit under the stem, not above it');

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });
}
