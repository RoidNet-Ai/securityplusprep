// STATUS 26 Dec 2026: these frames were RE-CUT, not failing. The five domain
// rows gained a small icon, which takes width from the label, so "General
// Security Concepts" and "Security Architecture" wrap to two lines and
// everything below moves. Counts unchanged: 422 questions, 100 free, 322
// locked, 7% mastery.
// Screenshot GENERATOR, not a test: it writes the store screenshots and
// compares nothing. Run with:
//   flutter test test/screenshot_test.dart --update-goldens
// Images land in test/screenshots/*.png and are uploaded by CI.
//
// It does run inside `flutter test`, and it passes whatever those images
// contain, so a screen regression will NOT turn the suite red. That is
// deliberate: golden pixels fail on a Flutter version bump or a font fallback
// change, and a lane nobody can act on teaches everyone to ignore red. Guards
// for what a screen must say live in tests that assert text, such as
// test/placeholder_render_test.dart.

import 'dart:convert';
import 'dart:io';

import 'package:securityplusprep/features/exam/exam_page.dart';
import 'package:securityplusprep/features/home/home_page.dart';
import 'package:securityplusprep/features/quiz/quiz_page.dart';
import 'package:securityplusprep/core/billing/billing.dart';
import 'package:securityplusprep/core/billing/store.dart';
import 'package:securityplusprep/features/paywall/paywall_page.dart';

import 'support/fake_store.dart';
import 'package:securityplusprep/features/quiz/session.dart';
import 'package:securityplusprep/features/stats/stats_page.dart';
import 'package:securityplusprep/features/practice/practice_page.dart';
import 'package:securityplusprep/features/search/search_page.dart';
import 'package:securityplusprep/features/settings/settings_page.dart';
import 'package:securityplusprep/features/glossary/glossary_page.dart';
import 'package:securityplusprep/core/models/question.dart';
import 'package:securityplusprep/core/data/question_repository.dart';
import 'package:securityplusprep/core/state/app_state.dart';
import 'package:securityplusprep/core/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _loadFonts() async {
  Future<ByteData> b(String path) =>
      Future.value(File(path).readAsBytesSync().buffer.asByteData());
  // The faces the app itself ships, so a frame is a picture of this app rather
  // than of a font stack chosen for the test.
  final almarai = FontLoader('Almarai')
    ..addFont(b('assets/fonts/Almarai-Regular.ttf'))
    ..addFont(b('assets/fonts/Almarai-Bold.ttf'));
  await almarai.load();
  final noto = FontLoader('Noto Sans')
    ..addFont(b('assets/fonts/NotoSans-Regular.ttf'));
  await noto.load();
  // A missing icon font is fatal, not skipped: without it every icon in every
  // frame is an empty box and the capture still passes. A set that ships boxes
  // is worse than a red run.
  final root = Platform.environment['FLUTTER_ROOT'];
  final icons = root == null || root.isEmpty
      ? null
      : File('$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (icons == null || !icons.existsSync()) {
    throw StateError('MaterialIcons font not found under FLUTTER_ROOT: $root');
  }
  final l = FontLoader('MaterialIcons')
    ..addFont(Future.value(icons.readAsBytesSync().buffer.asByteData()));
  await l.load();
}

String _lang = 'en';
Brightness _bright = Brightness.light;

// Seeded repository so screenshot goldens are deterministic: an unseeded
// Random() shuffles answer choices differently every run.
final _repo = QuestionRepository(shuffleSeed: 7);

Future<void> _pumpScreen(
  WidgetTester tester,
  Widget child,
  SharedPreferences prefs, {
  // When true the screen is handed the test store, so a paywall can be captured
  // in its selling state from prices the test supplies rather than from a debug
  // branch inside the widget.
  bool withStore = false,
}) async {
  // Phone logical size (390x844 dp) at 3x so store-frame text reads
  // like a real phone, not a tablet.
  // Tear the previous frame down before building the next one. Riverpod keeps a
  // notifier across pumps in the same test, so a frame that changes the billing
  // state would otherwise render from the state the last frame left behind.
  await tester.pumpWidget(const SizedBox.shrink());
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        prefsProvider.overrideWithValue(prefs),
        questionRepositoryProvider.overrideWithValue(_repo),
        // Always present, so the override count never changes between pumps:
        // Riverpod refuses a ProviderScope whose override list grows or shrinks.
        // The state is the test's, not RevenueCat's, because a build with no key
        // never gets far enough to load an offering.
        billingProvider.overrideWith(() => FakeBilling(BillingState(
              configured: withStore,
              current: withStore ? const StoreOfferings(plans: FakeStore.plans) : null,
            ))),
        storeGatewayProvider
            .overrideWithValue(withStore ? const FakeStore() : const EmptyStore()),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.forLocale(AppTheme.build(_bright), Locale(_lang)),
        locale: Locale(_lang),
        supportedLocales: const [Locale('en'), Locale('es'), Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: child,
      ),
    ),
  );
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 900)));
  await tester.pumpAndSettle();
  await tester.pump(const Duration(milliseconds: 100));
}


void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('generate store screenshots', (tester) async {
    await _loadFonts();
    // Seed realistic progress from real bank ids so the home screenshot
    // shows a live app, including the weakest-area card.
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final bank = _repo;
    final all = await tester.runAsync(() => bank.allQuestions()) ?? [];
    final catIds = <String>[];
    for (final q in all) {
      if (!catIds.contains(q.categoryId)) catIds.add(q.categoryId);
    }
    final catA = all.where((q) => q.categoryId == catIds.first).toList();
    final catB = catIds.length > 1
        ? all.where((q) => q.categoryId == catIds[1]).toList()
        : <Question>[];
    // The exam below says 75 of 90, and the app writes an attempt for every
    // question an exam asked before it writes the result. So the 90 questions
    // the exam asked are answered, 75 of them right, spread across the bank
    // rather than in one block: a 90-question result with 27 attempts behind
    // it is a learner who cannot exist.
    const examTaken = '2026-12-18';
    final step = (all.length / 90).ceil().clamp(1, all.length);
    final examQs = <Question>[];
    for (var i = 0; i < all.length && examQs.length < 90; i += step) {
      examQs.add(all[i]);
    }
    final demoAttempts = <String, int>{
      for (final q in examQs) q.id: 1,
      for (final q in catA.take(15)) q.id: 1,
      for (final q in catB.take(12)) q.id: 1,
    };
    final demoCorrect = <String, int>{
      for (final q in examQs.take(75)) q.id: 1,
      for (final q in catA.take(12)) q.id: 1,
      for (final q in catB.take(8)) q.id: 1,
    };
    final demoMissed = {for (final q in catB.skip(4).take(2)) q.id: 0};
    SharedPreferences.setMockInitialValues({
      'progress_v1': jsonEncode({
        'attempts': demoAttempts,
        'correct': demoCorrect,
        'missedStreak': demoMissed,
        'bookmarks': <String>[],
        'exams': <dynamic>[
          {
            'categoryId': 'mixed',
            'correct': 75,
            'total': 90,
            'passed': true,
            'secondsUsed': 4200,
            'dateIso': examTaken,
          },
        ],
        'daily': {today: 14},
        'themeCode': 'system',
        'dailyGoal': 20,
        'onboarded': true,
        'targetClass': 'A',
        'endorsements': <String>[],
        'disclaimerAccepted': true,
        'lastCategory': 'd1',
      }),
    });
    final prefs = (await tester.runAsync(SharedPreferences.getInstance))!;

    final repo = _repo;
    final general = (await tester.runAsync(() => repo.questionsFor('d1')))!;
    final hazmat = (await tester.runAsync(() => repo.questionsFor('d4')))!;

    // The images are generated, not compared: this file is the store screenshot
    // generator, and comparing pixels across Flutter versions fails on text
    // metrics alone. Regenerating (--update-goldens) always writes them, and
    // GOLDENS=1 asks for a real comparison.
    var compared = 0;
    Future<void> shot(String name) async {
      if (!autoUpdateGoldenFiles && Platform.environment['GOLDENS'] != '1') {
        return;
      }
      compared++;
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('screenshots/$_lang/$name.png'));
    }

    Future<void> answered(List<Question> qs, String cat, bool right) async {
      final q = qs.first;
      final pick = right ? q.answerIndex : (q.answerIndex + 1) % q.choices.length;
      await tester.tap(find.text(q.choices[pick]));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
    }

    // Warm the question cache so the first screen renders loaded data.
    await _pumpScreen(tester, const HomePage(), prefs);
    await _pumpScreen(tester, const HomePage(), prefs);

    for (final lang in ['en', 'ar', 'es']) {
      _lang = lang;
      _bright = Brightness.light;
      await _pumpScreen(tester, const HomePage(), prefs);
      await shot('01_home');

      final qs = general.take(5).toList();
      final quiz = QuizConfig(
        title: 'General Security Concepts',
        questions: qs,
        mode: QuizMode.practice,
        categoryId: 'd1',
      );
      await _pumpScreen(tester, QuizPage(config: quiz), prefs);
      await answered(qs, 'd1', false);
      await shot('02_quiz');
      // The paywall is the one screen that sells and it had no frame at all: it
      // appeared only in device captures, so a change to it could not be looked
      // at before it shipped. This is the state it shows when the store does not
      // answer, which is also what a build with no RevenueCat key renders and
      // what a user offline sees.
      await _pumpScreen(
          tester,
          const PaywallPage(args: PaywallArgs(source: PaywallSource.limit)),
          prefs);
      await shot('03_paywall');
      // The same screen with an offering, supplied by the test rather than by the
      // widget: the selling state has to be on record too, and the only honest way
      // to draw prices in a test is to hand the screen a store.
      await _pumpScreen(
          tester,
          const PaywallPage(args: PaywallArgs(source: PaywallSource.limit)),
          prefs,
          withStore: true);
      await shot('03b_paywall_plans');
      await _pumpScreen(tester, const ExamPage(), prefs);
      await shot('04_exam');
      await _pumpScreen(tester, const StatsPage(), prefs);
      await shot('05_stats');
      await _pumpScreen(tester, const PracticePage(), prefs);
      await shot('06_practice');

      _bright = Brightness.dark;
      final hq = hazmat.take(5).toList();
      await _pumpScreen(
          tester,
          QuizPage(
              config: QuizConfig(
                  title: 'Security Operations',
                  questions: hq,
                  mode: QuizMode.practice,
                  categoryId: 'd4')),
          prefs);
      await answered(hq, 'd4', true);
      await shot('07_dark_quiz');
      await _pumpScreen(tester, const HomePage(), prefs);
      await shot('08_dark_home');

      _bright = Brightness.light;
      await _pumpScreen(tester, const SearchPage(), prefs);
      await tester.enterText(find.byType(TextField), 'encryption');
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 400)));
      await tester.pumpAndSettle();
      await shot('09_search');
      await _pumpScreen(tester, const SettingsPage(), prefs);
      await shot('10_settings');
      await _pumpScreen(tester, const GlossaryPage(initialQuery: 'SIEM'), prefs);
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 400)));
      await tester.pumpAndSettle();
      await shot('12_glossary');

      final dq = general.skip(7).take(5).toList();
      await _pumpScreen(
          tester,
          QuizPage(
              config: QuizConfig(
                  title: 'General Security Concepts',
                  questions: dq,
                  mode: QuizMode.practice,
                  categoryId: 'daily')),
          prefs);
      await answered(dq, 'daily', true);
      await shot('11_daily');

      // Rendering the frames is the job here; comparing them is not, unless GOLDENS=1 or
      // --update-goldens. A plain run used to report green having examined no pixel at all, which
      // is how three reports came to rest on this file. Say so instead.
      if (compared == 0) {
        markTestSkipped('store screenshot generator: frames rendered, none compared '
            '(pass GOLDENS=1 to compare them, --update-goldens to rewrite them)');
      }
    }
  });
}
