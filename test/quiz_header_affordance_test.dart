// The glossary shortcut has to look like a glossary.
//
// It used to be Icons.abc, which reads as a text-size control: someone who had
// been looking at the quiz screen all evening described it to me as exactly that.
// A control nobody can name is worse than no control, so the letters are gone and
// a book stands in their place. This test keeps them gone.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('no screen uses the letters "abc" as an icon', () {
    final offenders = <String>[];
    for (final f in Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))) {
      if (f.readAsStringSync().contains('Icons.abc')) offenders.add(f.path);
    }
    expect(offenders, isEmpty,
        reason: 'Icons.abc reads as a text-size control, not as a glossary: '
            '$offenders');
  });

  test('the quiz header glossary action carries a book and its name', () {
    final src = File('lib/features/quiz/quiz_page.dart').readAsStringSync();
    final glossary = src.indexOf("context.tr('glossaryTitle')");
    expect(glossary, greaterThan(-1));
    // The icon sits within the same IconButton, after the tooltip line.
    final window = src.substring(glossary, glossary + 700);
    expect(window, contains('Icons.book'),
        reason: 'the glossary shortcut should be drawn as a book');
  });

  test('the app does not pin the system text scale', () {
    // The phone's accessibility text size is the only text-size control this app
    // has, and an exam-prep app is used by people who need it. A MediaQuery that
    // replaces textScaler with a fixed value, or a TextScaler.linear, would take
    // that away.
    final offenders = <String>[];
    for (final f in Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))) {
      final s = f.readAsStringSync();
      if (s.contains('TextScaler.linear') ||
          s.contains('textScaleFactor') ||
          s.contains('textScaler:')) {
        offenders.add(f.path);
      }
    }
    expect(offenders, isEmpty,
        reason: 'the system text scale must reach the app untouched: $offenders');
  });
}
