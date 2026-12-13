// The Latin zero in "0/2172" and in the review tabs was not three bugs, it was
// one class: a number interpolated into a visible string without going through
// the digit converter. This guard covers the class rather than the instances.
//
// Two ways a number reaches the screen:
//   - through context.tr(...), which converts the whole finished string, so an
//     argument passed to tr is already covered;
//   - through a raw interpolation in a Text, which is only covered when it is
//     wrapped in localizeDigits.
// Anything else is an offender unless it is marked no-digit-ok with a reason.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:securityplusprep/core/l10n/digits.dart';

/// The balanced text inside the parentheses that open at [start].
String _inner(String text, int start) {
  var depth = 0;
  for (var i = start; i < text.length; i++) {
    if (text[i] == '(') {
      depth++;
    } else if (text[i] == ')') {
      depth--;
      if (depth == 0) return text.substring(start + 1, i);
    }
  }
  return text.substring(start + 1);
}

void main() {
  test('the converter does what the rule says', () {
    // 0x660..0x669 are the Arabic-Indic digits, 0x66B the decimal separator,
    // 0x66A the percent sign.
    expect(localizeDigits('0123456789', 'ar').codeUnits,
        [for (var i = 0; i < 10; i++) 0x660 + i]);
    expect(localizeDigits('83%', 'ar').codeUnits.last, 0x66A);
    expect(localizeDigits('4.5', 'ar').codeUnits[1], 0x66B);
    expect(localizeDigits('0/2172', 'en'), '0/2172');
    expect(localizeDigits('0/2172', 'es'), '0/2172');
  });

  test('every interpolated number in a visible string goes through a converter',
      () {
    final offenders = <String>[];
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));

    for (final f in files) {
      final src = f.readAsStringSync();
      final lines = src.split('\n');
      for (final m in RegExp(r'\b(Text|Tab)\s*\(').allMatches(src)) {
        final inner = _inner(src, m.end - 1);
        if (!inner.contains(r'$')) continue;
        if (inner.contains('localizeDigits')) continue;
        // context.tr converts the finished string, arguments included.
        if (inner.contains('.tr(')) continue;
        final line = src.substring(0, m.start).split('\n').length;
        final context = lines.sublist(line > 4 ? line - 4 : 0, line).join('\n');
        if (context.contains('no-digit-ok') || inner.contains('no-digit-ok')) {
          continue;
        }
        offenders.add('${f.path}:$line ${inner.replaceAll('\n', ' ').trim()}');
      }
    }
    expect(
        offenders,
        isEmpty,
        reason: 'a number interpolated into a visible string must go through '
            'localizeDigits (or be marked no-digit-ok with a reason): '
            '${offenders.take(5).join(' | ')}');
  });
}
