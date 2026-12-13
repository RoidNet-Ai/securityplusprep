// Widget-level proof of the exam clock. This is NOT a device proof: it runs the
// widget in the test harness. It covers two facts a device pass would also
// cover, and nothing about how the app behaves under a real system clock,
// backgrounding or a slow frame.
//
// 1. A 90-minute limit renders 90:00 at the start, from the configured constant.
// 2. The clock decrements once per second and the paper submits itself at zero.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:securityplusprep/core/config/app_config.dart';
import 'package:securityplusprep/core/l10n/strings.dart';
import 'package:securityplusprep/core/models/question.dart';
import 'package:securityplusprep/core/state/app_state.dart';
import 'package:securityplusprep/core/theme/app_theme.dart';
import 'package:securityplusprep/features/quiz/quiz_page.dart';
import 'package:securityplusprep/features/quiz/results_page.dart';
import 'package:securityplusprep/features/quiz/session.dart';

Question _q(String id) => Question(
      id: id,
      categoryId: 'd1',
      question: 'Question $id?',
      choices: const ['a', 'b', 'c', 'd'],
      answerIndex: 0,
      explanation: 'x',
      source: 'test',
    );

Future<void> _pump(WidgetTester tester, QuizConfig config) async {
  SharedPreferences.setMockInitialValues({'onboarded': true});
  final prefs = await SharedPreferences.getInstance();
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  // The quiz finishes with context.pushReplacement('/results'), so the harness
  // needs the routes the app has. Without them the submit path throws and the
  // test would be checking a navigation that never happened.
  final router = GoRouter(routes: [
    GoRoute(path: '/', builder: (c, s) => QuizPage(config: config)),
    GoRoute(
        path: '/results',
        builder: (c, s) => ResultsPage(outcome: s.extra! as QuizOutcome)),
  ]);
  await tester.pumpWidget(ProviderScope(
    overrides: [prefsProvider.overrideWithValue(prefs)],
    child: MaterialApp.router(
      theme: AppTheme.forLocale(AppTheme.build(Brightness.light), const Locale('en')),
      locale: const Locale('en'),
      supportedLocales: const [Locale('en'), Locale('es'), Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: router,
    ),
  ));
  await tester.pump();
}

void main() {
  testWidgets('the full-mock clock starts at the configured 90 minutes',
      (tester) async {
    expect(AppConfig.fullMockDurationSec, 90 * 60,
        reason: 'the published paper is 90 minutes');
    await _pump(
        tester,
        QuizConfig(
          title: 'Full-length mock',
          questions: [_q('a'), _q('b')],
          mode: QuizMode.exam,
          categoryId: 'fullmock',
          timeLimitSec: AppConfig.fullMockDurationSec,
        ));
    expect(find.text('90:00'), findsOneWidget,
        reason: 'the clock must start at the configured limit, not at a rounded '
            'or shortened value');
  });

  testWidgets('the clock decrements and submits itself at zero', (tester) async {
    await _pump(
        tester,
        QuizConfig(
          title: 'Short clock',
          questions: [_q('a'), _q('b')],
          mode: QuizMode.exam,
          categoryId: 'test',
          timeLimitSec: 3,
        ));
    expect(find.text('00:03'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('00:02'), findsOneWidget,
        reason: 'one second passed, so the clock must read one less');
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('00:01'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    // _finish awaits the progress writes before it navigates, so the harness has
    // to let real async work run before the results screen can appear.
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pumpAndSettle();
    // At zero the paper finishes on its own and the results screen is on top.
    // The quiz page stays mounted underneath (the results are pushed, not
    // replaced), so the assertion is about what is showing, not what exists.
    // The score line is always on the results screen; "Review answers" is not,
    // because nothing was answered before the clock ran out.
    final score = Strings('en').t('resultsScore', {'correct': '0', 'total': '2'});
    // The results screen renders the percentage and the score in one line, so
    // this is a substring match on the score it must contain.
    expect(find.textContaining(score), findsWidgets,
        reason: 'the paper should submit itself when the clock reaches zero and '
            'show the results screen');

    // Drop the tree and drain any pending timer, or the binding reports a
    // pending timer as a failure after the test.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });
}
