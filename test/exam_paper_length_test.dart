// The exam tile's number is a promise about the paper the student will sit.
// It used to show the configured length whatever the paper turned out to be,
// which is the same defect class as a template rendering itself: the screen
// stating a fact it did not check.
//
// The decisive case is a bank too small to fill the paper: the tile must show
// what will actually be sat, not the target.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:securityplusprep/core/config/app_config.dart';
import 'package:securityplusprep/core/data/question_repository.dart';
import 'package:securityplusprep/core/exam/full_mock.dart';
import 'package:securityplusprep/core/models/question.dart';
import 'package:securityplusprep/core/monetization/free_tier.dart';
import 'package:securityplusprep/core/state/app_state.dart';
import 'package:securityplusprep/core/theme/app_theme.dart';
import 'package:securityplusprep/features/exam/exam_page.dart';

Question _q(String id, String cat) => Question(
      id: id,
      categoryId: cat,
      question: 'Question $id?',
      choices: const ['a', 'b', 'c', 'd'],
      answerIndex: 0,
      explanation: 'x',
      source: 'test',
    );

void main() {
  testWidgets('the tile shows the paper that will be sat, not the target',
      (tester) async {
    SharedPreferences.setMockInitialValues({'onboarded': true});
    final prefs = await SharedPreferences.getInstance();
    // A bank of eight questions across two categories: far short of the
    // configured length.
    final small = [
      for (var i = 0; i < 4; i++) _q('t1-$i', 'd1'),
      for (var i = 0; i < 4; i++) _q('t2-$i', 'd3'),
    ];
    const cats = <QuizCategory>[
      QuizCategory(id: 'd1', title: 'One', subtitle: 'one', icon: 'shield'),
      QuizCategory(id: 'd3', title: 'Three', subtitle: 'three', icon: 'shield'),
    ];
    // The free mock is drawn from the free pool (35% per domain, cap 100):
    // 2 of each 4-question domain here, so the paper that will be sat is
    // the gated one, and the tile must say that number.
    final gate = FreeTierGate(bank: small, pro: false);
    final paper =
        buildFullMock(categories: cats, all: gate.unlockedOnly(small));
    expect(paper.length, lessThan(AppConfig.fullMockQuestionCount),
        reason: 'this test is meaningless if the small bank can fill the paper');
    expect(paper.length, gate.totalUnlocked,
        reason: 'every question the free tier opens should be in the paper');

    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        prefsProvider.overrideWithValue(prefs),
        allQuestionsProvider.overrideWith((ref) async => small),
        categoriesProvider.overrideWith((ref) async => cats),
      ],
      child: MaterialApp(
        theme: AppTheme.forLocale(AppTheme.build(Brightness.light), const Locale('en')),
        locale: const Locale('en'),
        supportedLocales: const [Locale('en'), Locale('es'), Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: const ExamPage(),
      ),
    ));
    await tester.pumpAndSettle();

    final shown = find.textContaining('${paper.length} questions');
    expect(shown, findsWidgets,
        reason: 'the tile should say "${paper.length} questions", the paper it '
            'will start, not the configured ${AppConfig.fullMockQuestionCount}');
    // Exact text, not a substring: the note under the tile legitimately says
    // the real paper is up to 90 questions, and a substring match would hit it.
    expect(find.text('${AppConfig.fullMockQuestionCount} questions'), findsNothing,
        reason: 'the tile is still showing the configured length');

    // Let the tree go before the test ends so a pending frame callback is not
    // reported as a leak.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });
}
