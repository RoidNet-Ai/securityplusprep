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

  test('a numeral inside a Latin name stays Latin', () {
    // The numeral rule is about Arabic prose, not about names. A candidate
    // searches for SHA-256 and meets it on the paper; SHA-٢٥٦ is a translated
    // app, not a written one. Both directions are pinned so a later change to
    // the converter cannot quietly pick the other side.
    expect(toArabicDigits('SHA-256'), 'SHA-256');
    expect(toArabicDigits('TLS 1.2'), 'TLS 1.2');
    expect(toArabicDigits('802.1X'), '802.1X');
    expect(toArabicDigits('IPv4 and Base64'), 'IPv4 and Base64');
    expect(toArabicDigits('المنفذ 443 مفتوح'), 'المنفذ ٤٤٣ مفتوح');
    expect(toArabicDigits('النسبة 83%'), 'النسبة ٨٣٪');
    expect(localizeDigits('0/2172', 'ar'), '٠/٢١٧٢');
    // An IP address or CIDR block is an identifier, not a number.
    expect(toArabicDigits('10.0.0.0/8 و172.16.0.0/12'), '10.0.0.0/8 و172.16.0.0/12');
    expect(toArabicDigits('المنفذ 443 و10.0.0.0/8'), 'المنفذ ٤٤٣ و10.0.0.0/8');
    expect(withoutLatinNames('10.0.0.0/8 عند المنفذ 443'), ' عند المنفذ 443');
    // A full stop is the decimal separator only between two digits. Converting
    // every full stop made each Arabic sentence end with ٫ instead of a stop.
    expect(toArabicDigits('انتهى النص.'), 'انتهى النص.');
    expect(toArabicDigits('٤.٥ من ١٠.'), '٤٫٥ من ١٠.');
    expect(localizeDigits('4.5', 'ar').codeUnits[1], 0x66B);
    // A name is removed, not replaced, so the text around it is untouched.
    expect(withoutLatinNames('SHA-256 عند المنفذ 443'), ' عند المنفذ 443');
  });

  test('every interpolated number in a visible string goes through a converter',
      () {
    final offenders = <String>[];
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));
    expect(files, isNotEmpty,
        reason: 'lib/ is the subject of this test; an empty listing would pass every check below');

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
        // An exemption must say why. A bare marker is how a marker list stops
        // meaning anything: the next reader sees no-digit-ok and cannot tell
        // whether anyone thought about it.
        final marker = RegExp(r'no-digit-ok:\s*\S').hasMatch(context) ||
            RegExp(r'no-digit-ok:\s*\S').hasMatch(inner);
        if (marker) {
          continue;
        }
        offenders.add('${f.path}:$line ${inner.replaceAll('\n', ' ').trim()}');
      }
    }
    expect(
        offenders,
        isEmpty,
        reason: 'a number interpolated into a visible string must go through '
            'localizeDigits (or be marked no-digit-ok: <reason> on the same line): '
            '${offenders.take(5).join(' | ')}');
  });

  test('a price keeps the store code and localises the amount', () {
    // Ruling of 2026-12-13: the amount is ours to present, the currency code is
    // the store's and stays exactly as it returned it. Both cases are pinned
    // because a currency amount and a protocol name have the same shape, and only
    // the code list separates them: USD 1.15 converts, TLS 1.2 must not.
    expect(localizeDigits('USD 1.15', 'ar'), 'USD ١٫١٥');
    expect(localizeDigits('59.99', 'ar'), '٥٩٫٩٩');
    expect(localizeDigits('TRY 149.00', 'ar'), 'TRY ١٤٩٫٠٠');
    expect(localizeDigits('TLS 1.2', 'ar'), 'TLS 1.2');
    expect(localizeDigits('SHA-256', 'ar'), 'SHA-256');
    expect(localizeDigits('USD 1.15', 'en'), 'USD 1.15');
    expect(localizeDigits('USD 1.15', 'es'), 'USD 1.15');
  });
}
