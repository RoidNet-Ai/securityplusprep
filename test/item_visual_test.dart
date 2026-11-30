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

  testWidgets('sequence and match editors render', (tester) async {
    await _loadFonts();
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await pump(tester, _seq, prefs);
    expect(find.text('Preparation'), findsOneWidget);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('itemtypes/sequence.png'));

    await pump(tester, _match, prefs);
    expect(find.text('SLE'), findsOneWidget);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('itemtypes/match.png'));
  });
}
