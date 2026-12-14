// The Arabic screen must not show a Latin digit in its chrome.
//
// Content is exempt and that is correct: a question stem, an option or an
// explanation quotes the material, and the material writes "TCP 443",
// "NIST SP 800-88", "SHA-256". So the walk skips any Text under ExamContent and
// checks everything else, which is the interface: the counter, the buttons, the
// labels, the timer, the score line.
//
// The exemption is by widget, not by pattern and not by a list of allowed
// strings: a question that happens to read like a counter cannot be
// misclassified, and nobody has to prune a whitelist later.
import 'dart:io';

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
import 'package:securityplusprep/core/widgets/exam_content.dart';
import 'package:securityplusprep/features/quiz/quiz_page.dart';
import 'package:securityplusprep/features/quiz/session.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_store.dart';

final _ascii = RegExp(r'[0-9]');

Future<void> _loadFonts() async {
  Future<ByteData> b(String path) =>
      Future.value(File(path).readAsBytesSync().buffer.asByteData());
  await (FontLoader('Almarai')
        ..addFont(b('assets/fonts/Almarai-Regular.ttf'))
        ..addFont(b('assets/fonts/Almarai-Bold.ttf')))
      .load();
  await (FontLoader('Noto Sans')..addFont(b('assets/fonts/NotoSans-Regular.ttf')))
      .load();
  final icons = File(
      '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (icons.existsSync()) {
    await (FontLoader('MaterialIcons')
          ..addFont(Future.value(icons.readAsBytesSync().buffer.asByteData())))
        .load();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('the Arabic quiz chrome carries no Latin digit', (tester) async {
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
            title: 'العمليات الأمنية',
            questions: questions,
            mode: QuizMode.practice,
            categoryId: questions.first.categoryId,
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    var chrome = 0;
    var skipped = 0;
    final offenders = <String>[];
    for (final element in find.byType(RichText).evaluate()) {
      final text = (element.widget as RichText).text.toPlainText();
      if (text.trim().isEmpty) continue;
      if (element.findAncestorWidgetOfExactType<ExamContent>() != null) {
        skipped++;
        continue;
      }
      chrome++;
      if (_ascii.hasMatch(text)) offenders.add('"$text"');
    }

    // Floors, so a walk that found nothing cannot pass: the counter and the
    // buttons are chrome, and the stem, options and explanation are content.
    expect(chrome, greaterThanOrEqualTo(2),
        reason: 'only $chrome chrome texts were read, so this walk proved nothing');
    expect(skipped, greaterThanOrEqualTo(4),
        reason: 'only $skipped content texts were skipped, so the marker is not '
            'wrapping the stem, the options and the explanation');
    expect(offenders, isEmpty,
        reason: 'these chrome strings carry Latin digits on an Arabic screen, so '
            'a number reached the screen without the converter:\n'
            '${offenders.join('\n')}');
  });
}
