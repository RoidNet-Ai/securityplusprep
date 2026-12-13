// A string table placeholder that a call site does not fill renders literally:
// the home page shipped "{n} questions" on every domain row in English and
// Spanish because the strings used {n} and the widget passed {q}. Reading the
// committed golden is how it was found; this is how it stays found.
//
// It pumps the screens that render numbers and asserts no literal brace
// reaches the screen, in every language.
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:securityplusprep/core/data/question_repository.dart';
import 'package:securityplusprep/core/l10n/plural.dart';
import 'package:securityplusprep/core/l10n/strings.dart';
import 'package:securityplusprep/core/state/app_state.dart';
import 'package:securityplusprep/core/theme/app_theme.dart';
import 'package:securityplusprep/features/exam/exam_page.dart';
import 'package:securityplusprep/features/home/home_page.dart';
import 'package:securityplusprep/features/practice/practice_page.dart';
import 'package:securityplusprep/features/review/review_page.dart';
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

  final screens = <String, Widget>{
    'home': const HomePage(),
    'practice': const PracticePage(),
    'stats': const StatsPage(),
    'exam': const ExamPage(),
    'review': const ReviewPage(),
  };

  for (final lang in ['en', 'es', 'ar']) {
    for (final entry in screens.entries) {
      testWidgets('${entry.key} shows no unfilled placeholder in $lang',
          (tester) async {
        await _fonts();
        SharedPreferences.setMockInitialValues({
          'onboarded': true,
          'daily': {'2026-12-13': 14},
        });
        final prefs = await SharedPreferences.getInstance();
        // Warm the bank first: without it the domain rows render their empty
        // state and this test would pass over the very row it is about.
        await tester.runAsync(() => repo.allQuestions());
        await tester.runAsync(() => repo.categories());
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
            home: entry.value,
          ),
        ));
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 500)));
        await tester.pumpAndSettle();

        // The screen has to have rendered something first: an empty tree would
        // pass this over nothing.
        expect(find.byType(Scaffold), findsWidgets,
            reason: '${entry.key} rendered nothing');
        if (entry.key == 'home') {
          // The count row is the subject of this test on the home screen, so it
          // has to be on screen before "no template appears" means anything.
          final word = switch (lang) {
            'ar' => 'سؤال',
            'es' => 'preguntas',
            _ => 'questions',
          };
          expect(find.textContaining(word), findsWidgets,
              reason: 'the count row never rendered on the home screen in $lang, '
                  'so this test would pass over nothing');
        }

        if (entry.key == 'home') {
          // Meaning, not pixels: the row must read exactly the phrase the
          // plural helper builds for that count. A template that adds a noun of
          // its own shows "429 questions questions" and is caught here.
          final d1 = (await tester.runAsync(() => repo.questionsFor('d1')))!;
          expect(d1, isNotEmpty, reason: 'd1 loaded empty');
          final expected =
              countPhrase(d1.length, countQuestions, lang);
          expect(find.text(expected), findsWidgets,
              reason: 'the home row should read "$expected" in $lang');
        }

        final rendered = <String>[];
        for (final e in find.byType(Text).evaluate().followedBy(find.byType(RichText).evaluate())) {
          final w = e.widget;
          if (w is Text) {
            rendered.add(w.data ?? w.textSpan?.toPlainText() ?? '');
          } else if (w is RichText) {
            rendered.add(w.text.toPlainText());
          }
        }
        expect(rendered, isNotEmpty, reason: '${entry.key} rendered no text');
        // Every template in this locale's table, verbatim. If one of them is on
        // screen, a call site did not fill a placeholder.
        final templates = [
          for (final v in Strings.debugTable[lang]!.values)
            if (v.contains('{')) v
        ];
        expect(templates, isNotEmpty, reason: 'no templates in $lang');
        final hits = [
          for (final t in templates)
            for (final r in rendered)
              if (r.contains(t)) t
        ];
        expect(hits, isEmpty,
            reason: '${entry.key} in $lang shows an unfilled placeholder: $hits');
      });
    }
  }
}
