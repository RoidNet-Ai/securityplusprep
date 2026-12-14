// A number written in Arabic-Indic digits has to reach the screen in order,
// not merely in the right alphabet.
//
// test/arabic_digit_guard_test.dart covers the alphabet: every interpolated
// number goes through the converter. It cannot see this. A figure run inside an
// Arabic line is laid out as its own left-to-right stretch while the words
// around it run right to left, so "٥ من أصل ١٨" can be drawn as "١٨ من أصل ٥"
// with every digit correct. No string test can catch that, because the string
// was never wrong; only the laid-out line shows which way the figures go.
//
// So this measures the laid-out line: the drawn order of the digits, read off
// their boxes, has to match the order they are written in.
import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:securityplusprep/core/billing/billing.dart';
import 'package:securityplusprep/core/billing/store.dart';
import 'package:securityplusprep/core/data/question_repository.dart';
import 'package:securityplusprep/core/models/question.dart';
import 'package:securityplusprep/core/state/app_state.dart';
import 'package:securityplusprep/core/theme/app_theme.dart';
import 'package:securityplusprep/features/quiz/quiz_page.dart';
import 'package:securityplusprep/features/quiz/session.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_store.dart';

final _isDigit = RegExp(r'[\u0660-\u0669]');
// A mark between two digits is still one number: it is exactly how a figure run
// gets pulled apart and drawn backwards, so the run is measured across it
// rather than split at it.
final _isMark = RegExp('[\u200E\u200F\u061C]');

/// The figure runs in [rp] whose drawn order is the reverse of the written
/// order, as "written -> drawn" pairs. Empty means every run reads forwards.
List<String> backwardsRuns(RenderParagraph rp) {
  final text = rp.text.toPlainText();
  final bad = <String>[];
  var i = 0;
  while (i < text.length) {
    if (!_isDigit.hasMatch(text[i])) {
      i++;
      continue;
    }
    final digits = <int>[];
    final written = StringBuffer();
    while (i < text.length && (_isDigit.hasMatch(text[i]) || _isMark.hasMatch(text[i]))) {
      if (_isDigit.hasMatch(text[i])) {
        digits.add(i);
        written.write(text[i]);
      }
      i++;
    }
    if (digits.length < 2) continue;
    final placed = [
      for (final d in digits)
        (
          rp.getBoxesForSelection(TextSelection(baseOffset: d, extentOffset: d + 1)),
          d,
        )
    ].where((p) => p.$1.isNotEmpty).toList()
      ..sort((a, b) => a.$1.first.left.compareTo(b.$1.first.left));
    if (placed.length != digits.length) continue;
    final drawn = placed.map((p) => text[p.$2]).join();
    if (drawn != written.toString()) bad.add('$written -> $drawn');
  }
  return bad;
}

Future<void> _loadFonts() async {
  Future<ByteData> b(String path) =>
      Future.value(File(path).readAsBytesSync().buffer.asByteData());
  final almarai = FontLoader('Almarai')
    ..addFont(b('assets/fonts/Almarai-Regular.ttf'))
    ..addFont(b('assets/fonts/Almarai-Bold.ttf'));
  await almarai.load();
  final noto = FontLoader('Noto Sans')
    ..addFont(b('assets/fonts/NotoSans-Regular.ttf'));
  await noto.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('the detector sees a run that is drawn backwards', (tester) async {
    // The proof that this guard can fail: a right-to-left mark inside a figure
    // run splits it, and the halves are then drawn in the wrong order. Written
    // order is ١٢٣; the drawn order is ٣١٢. Nothing about the digits changed.
    await tester.pumpWidget(const MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Center(child: Text('\u0661\u0662\u200F\u0663', style: TextStyle(fontSize: 32))),
      ),
    ));
    await tester.pumpAndSettle();
    final rp = tester.renderObject<RenderParagraph>(find.byType(RichText));
    expect(rp.text.toPlainText().replaceAll('\u200F', ''), '\u0661\u0662\u0663');
    expect(backwardsRuns(rp), isNotEmpty,
        reason: 'a right-to-left mark inside a figure run went unseen');
  });

  testWidgets('the question counter is drawn in the order it is written',
      (tester) async {
    await _loadFonts();
    SharedPreferences.setMockInitialValues({'progress_v1': '{}'});
    final prefs = await SharedPreferences.getInstance();
    final repo = QuestionRepository(shuffleSeed: 7);
    final all = (await tester.runAsync(() => repo.allQuestions()))!;
    final questions = <Question>[for (final q in all.take(12)) q];
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        prefsProvider.overrideWithValue(prefs),
        questionRepositoryProvider.overrideWithValue(repo),
        billingProvider.overrideWith(() => FakeBilling(const BillingState())),
        storeGatewayProvider.overrideWithValue(const EmptyStore()),
      ],
      child: MaterialApp(
        theme: AppTheme.forLocale(AppTheme.build(Brightness.light), const Locale('ar')),
        locale: const Locale('ar'),
        supportedLocales: const [Locale('en'), Locale('es'), Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: QuizPage(
          config: QuizConfig(
            title: 'Domain 1',
            questions: questions,
            mode: QuizMode.practice,
            categoryId: questions.first.categoryId,
            shuffleSeed: 7,
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    // "السؤال ١ من ١٢": two figure runs on one line, which is the shape that
    // can be drawn backwards.
    final counter = find.byWidgetPredicate(
      (w) => w is RichText && w.text.toPlainText().contains('من'),
    );
    expect(counter, findsWidgets, reason: 'the question counter is not on screen');
    final rp = tester.renderObjectList<RenderParagraph>(counter).firstWhere(
          (p) => _isDigit.hasMatch(p.text.toPlainText()),
        );
    final drawn = rp.text.toPlainText();
    expect(backwardsRuns(rp), isEmpty,
        reason: '"$drawn" is drawn backwards: ${backwardsRuns(rp)}');
  });
}
