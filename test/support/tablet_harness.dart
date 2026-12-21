// Shared pump for the tablet guard test and the tablet capture lane, so
// the screenshot Omar recaptures from is the layout the guard asserts.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:securityplusprep/core/data/question_repository.dart';
import 'package:securityplusprep/core/state/app_state.dart';
import 'package:securityplusprep/core/theme/app_theme.dart';
import 'package:securityplusprep/features/home/home_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The faces the app ships, so a capture is a picture of this app.
Future<void> loadAppFonts() async {
  Future<ByteData> b(String path) =>
      Future.value(File(path).readAsBytesSync().buffer.asByteData());
  final almarai = FontLoader('Almarai')
    ..addFont(b('assets/fonts/Almarai-Regular.ttf'))
    ..addFont(b('assets/fonts/Almarai-Bold.ttf'));
  await almarai.load();
  final noto = FontLoader('Noto Sans')
    ..addFont(b('assets/fonts/NotoSans-Regular.ttf'));
  await noto.load();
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

/// Home at [logical] size, Arabic, through the same TabletLayout wrapper
/// the app builder applies to every route.
Future<void> pumpHomeAt(WidgetTester tester, Size logical) async {
  final repo = QuestionRepository(shuffleSeed: 7);
  // Load the bank before pumping: the providers are futures, and a frame
  // captured before they land is an empty home page that proves nothing.
  final cats = await tester.runAsync(() => repo.categories()) ?? [];
  final all = await tester.runAsync(() => repo.allQuestions()) ?? [];
  if (cats.isEmpty || all.isEmpty) {
    throw StateError('question bank did not load: ${cats.length} domains, '
        '${all.length} questions');
  }
  SharedPreferences.setMockInitialValues({'onboarded': true});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(const SizedBox.shrink());
  tester.view.physicalSize = logical;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        prefsProvider.overrideWithValue(prefs),
        questionRepositoryProvider.overrideWithValue(repo),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.forLocale(AppTheme.build(Brightness.light),
            const Locale('ar')),
        locale: const Locale('ar'),
        supportedLocales: const [Locale('en'), Locale('es'), Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder: (context, child) => TabletLayout(child: child!),
        home: const HomePage(),
      ),
    ),
  );
  await tester
      .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 900)));
  await tester.pumpAndSettle();
  await tester.pump(const Duration(milliseconds: 100));
}
