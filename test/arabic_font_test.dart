// Arabic text must use the bundled Almarai font; other languages must not.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:securityplusprep/core/theme/app_theme.dart';

void main() {
  test('Arabic locale applies Almarai to every text style', () {
    final t = AppTheme.forLocale(
        AppTheme.build(Brightness.light), const Locale('ar'));
    for (final s in [
      t.textTheme.displayLarge,
      t.textTheme.titleLarge,
      t.textTheme.bodyMedium,
      t.textTheme.labelLarge,
    ]) {
      expect(s?.fontFamily, 'Almarai');
    }
  });

  // Latin locales used to keep the platform font, and a test pinned that. It is
  // the wrong rule for a store set: an English frame drawn in whatever face the
  // device chose cannot be reproduced on another machine, and a glyph the
  // platform lacks draws a box on a screen nobody inspected. Both faces ship.
  test('Latin locales use the bundled Noto Sans, never the platform font', () {
    for (final code in ['en', 'es']) {
      final t = AppTheme.forLocale(
          AppTheme.build(Brightness.light), Locale(code));
      expect(t.textTheme.bodyMedium?.fontFamily, 'Noto Sans');
      expect(t.textTheme.titleLarge?.fontFamily, 'Noto Sans');
      expect(t.textTheme.bodyMedium?.fontFamily, isNot('Almarai'));
    }
  });

  test('Almarai is bundled with its licence, not fetched at run time', () {
    final pub = File('pubspec.yaml').readAsStringSync();
    expect(pub, contains('family: Almarai'));
    for (final f in [
      'assets/fonts/Almarai-Regular.ttf',
      'assets/fonts/Almarai-Bold.ttf',
      'assets/fonts/Almarai-OFL.txt',
    ]) {
      expect(File(f).existsSync(), isTrue, reason: f);
      expect(pub, contains(f));
    }
    expect(pub, isNot(contains('google_fonts')));
    expect(pub, contains('family: Noto Sans'));
    for (final f in [
      'assets/fonts/NotoSans-Regular.ttf',
      'assets/fonts/NOTICE.txt',
    ]) {
      expect(File(f).existsSync(), isTrue, reason: f);
      expect(pub, contains(f));
    }
  });
}
