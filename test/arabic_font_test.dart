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

  test('other locales keep the platform font', () {
    for (final code in ['en', 'es']) {
      final t = AppTheme.forLocale(
          AppTheme.build(Brightness.light), Locale(code));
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
  });
}
