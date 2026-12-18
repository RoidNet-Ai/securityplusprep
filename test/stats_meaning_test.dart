// Meaning assertions for the stats screen, the same pattern as
// placeholder_render_test: assert the fact the screen must show, in every
// language, instead of comparing pixels.
//
// The expectations are built from the seed and from the bank, not from the
// string table. A test that reads its expectation out of the same table the
// screen reads cannot catch a wrong table: that is how "{n} questions" stayed
// green for weeks.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:securityplusprep/core/data/question_repository.dart';
import 'package:securityplusprep/core/l10n/digits.dart';
import 'package:securityplusprep/core/state/app_state.dart';
import 'package:securityplusprep/core/theme/app_theme.dart';
import 'package:securityplusprep/features/stats/stats_page.dart';

Future<void> _fonts() async {
  Future<ByteData> b(String p) =>
      Future.value(File(p).readAsBytesSync().buffer.asByteData());
  final r = FontLoader('Roboto')
    ..addFont(b('test/fonts/Roboto-Regular.ttf'))
    ..addFont(b('test/fonts/Roboto-Medium.ttf'))
    ..addFont(b('test/fonts/Roboto-Bold.ttf'));
  await r.load();
}

void main() {
  final repo = QuestionRepository(shuffleSeed: 7);

  for (final lang in ['en', 'es', 'ar']) {
    testWidgets('stats shows the seeded counts in $lang', (tester) async {
      await _fonts();
      final all = await tester.runAsync(() => repo.allQuestions()) ?? [];
      expect(all.length, greaterThan(100),
          reason: 'the bank did not load, so this test would assert over nothing');
      final ids = all.take(3).map((q) => q.id).toList();

      final today = DateTime.now().toIso8601String().substring(0, 10);
      SharedPreferences.setMockInitialValues({
        'onboarded': true,
        'progress_v1': jsonEncode({
          'attempts': {ids[0]: 1, ids[1]: 1, ids[2]: 1},
          'correct': {ids[0]: 1, ids[1]: 1},
          'missedStreak': <String, int>{},
          'bookmarks': <String>[],
          'exams': [
            {
              'categoryId': 'mixed',
              'correct': 75,
              'total': 90,
              'passed': true,
              'secondsUsed': 4200,
              'dateIso': today,
            }
          ],
          'daily': <String, int>{},
          'themeCode': 'system',
          'dailyGoal': 20,
          'targetClass': 'A',
          'endorsements': <String>[],
          'disclaimerAccepted': true,
        }),
      });
      final prefs = await SharedPreferences.getInstance();

      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(ProviderScope(
        overrides: [
          prefsProvider.overrideWithValue(prefs),
          questionRepositoryProvider.overrideWithValue(repo),
        ],
        child: MaterialApp(
          theme: AppTheme.forLocale(
              AppTheme.build(Brightness.light), Locale(lang)),
          locale: Locale(lang),
          supportedLocales: const [Locale('en'), Locale('es'), Locale('ar')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: const StatsPage(),
        ),
      ));
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 600)));
      await tester.pumpAndSettle();

      // Answered 3 of the bank, two of three correct, one 75/90 mock.
      // The counter groups thousands ("3/2,328"); the test must read the
      // same string the screen builds.
      String grp(int v) => v.toString().replaceAllMapped(
          RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',');
      final answered = localizeDigits('3/${grp(all.length)}', lang);
      final accuracy = localizeDigits('${(2 / 3 * 100).round()}%', lang);
      final mock = localizeDigits('75/90', lang);
      expect(find.text(answered), findsOneWidget,
          reason: 'the answered counter should read "$answered" in $lang');
      // The per-category tile can show the same percentage, so this is
      // "appears", not "appears once".
      expect(find.text(accuracy), findsWidgets,
          reason: 'accuracy should read "$accuracy" in $lang');
      expect(find.textContaining(mock), findsOneWidget,
          reason: 'the mock row should read "$mock" in $lang');
    });
  }
}
