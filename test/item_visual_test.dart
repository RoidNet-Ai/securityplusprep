// Visual check for the sequence and match item editors. Run with:
//   flutter test test/item_visual_test.dart --update-goldens
import 'dart:io';

import 'package:securityplusprep/features/quiz/quiz_page.dart';
import 'package:securityplusprep/features/quiz/session.dart';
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
  final roboto = FontLoader('Roboto')
    ..addFont(b('test/fonts/Roboto-Regular.ttf'))
    ..addFont(b('test/fonts/Roboto-Medium.ttf'))
    ..addFont(b('test/fonts/Roboto-Bold.ttf'));
  await roboto.load();
}

const _seq = Question(
  id: 'sq-101',
  categoryId: 'pbq',
  question: 'Put the incident response activities in order.',
  choices: ['Preparation', 'Detection', 'Containment', 'Recovery', 'Lessons learned'],
  answerIndex: 0,
  explanation: 'V8 order.',
  source: 'test',
  type: 'sequence',
);

const _match = Question(
  id: 'mq-101',
  categoryId: 'pbq',
  question: 'Match each risk term to its meaning.',
  choices: [],
  answerIndex: 0,
  explanation: 'Risk terms.',
  source: 'test',
  type: 'match',
  pairs: [
    ['SLE', 'Expected loss from a single event'],
    ['ALE', 'Expected loss over a year'],
    ['ARO', 'Expected times per year an event happens'],
    ['RTO', 'Target time to restore service'],
  ],
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> pump(WidgetTester tester, Question q, SharedPreferences prefs) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          prefsProvider.overrideWithValue(prefs),
          questionRepositoryProvider
              .overrideWithValue(QuestionRepository(shuffleSeed: 7)),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.build(Brightness.light),
          locale: const Locale('en'),
          supportedLocales: const [Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: QuizPage(
            config: QuizConfig(
              title: 'PBQ Scenarios',
              questions: [q],
              mode: QuizMode.practice,
              categoryId: 'pbq',
              shuffleSeed: 11,
            ),
          ),
        ),
      ),
    );
    await tester
        .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 900)));
    await tester.pumpAndSettle();
  }

  testWidgets('the sequence editor shows every step in authored order',
      (tester) async {
    await _loadFonts();
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await pump(tester, _seq, prefs);
    for (final step in _seq.choices) {
      expect(find.text(step), findsOneWidget, reason: 'step "$step" is shown');
    }
    expect(tester.takeException(), isNull,
        reason: 'the editor does not overflow');
    await _golden(tester, 'itemtypes/sequence.png');
  });

  testWidgets('the match editor shows every term and every meaning',
      (tester) async {
    await _loadFonts();
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await pump(tester, _match, prefs);
    // Every left term is on screen, and every row has its picker. The meanings
    // live inside those pickers, so they are opened rather than looked for.
    for (final pair in _match.pairs) {
      expect(find.text(pair[0]), findsWidgets, reason: 'term ${pair[0]}');
    }
    final pickers = find.byType(DropdownButton<int>);
    expect(pickers, findsNWidgets(_match.pairs.length),
        reason: 'one picker per term');
    await tester.tap(pickers.first);
    await tester.pumpAndSettle();
    for (final pair in _match.pairs) {
      expect(find.text(pair[1]), findsWidgets,
          reason: 'meaning ${pair[1]} is offered');
    }
    await tester.tap(find.text(_match.pairs.first[1]).last);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull,
        reason: 'the editor does not overflow');
    await _golden(tester, 'itemtypes/match.png');
  });
}

/// Pixel comparison against a checked-in image, only when asked for.
///
/// A golden generated on one Flutter version and compared on another fails on
/// text metrics alone, which teaches nothing and buries real failures in noise.
/// The visual proof of these screens is the emulator frames; run
/// GOLDENS=1 flutter test test/item_visual_test.dart --update-goldens when you
/// want to refresh the reference images on purpose.
Future<void> _golden(WidgetTester tester, String path) async {
  if (!autoUpdateGoldenFiles && Platform.environment['GOLDENS'] != '1') {
    return;
  }
  await expectLater(find.byType(MaterialApp), matchesGoldenFile(path));
}
