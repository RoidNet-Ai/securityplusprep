// Fleet rule: every numeral a user reads in the Arabic UI is Arabic-Indic
// (٠١٢٣٤٥٦٧٨٩) with ٫ as the decimal separator. This guards the string
// table, the Arabic explanations and the glossary, and it checks the
// converter that every render path goes through.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:securityplusprep/core/l10n/digits.dart';
import 'package:securityplusprep/core/l10n/strings.dart';

final _latinDigit = RegExp(r'[0-9]');

void main() {
  test('converter maps digits and the decimal separator', () {
    expect(toArabicDigits('12.5%'), '١٢٫٥٪');
    expect(localizeDigits('409', 'en'), '409');
    expect(localizeDigits('409', 'ar'), '٤٠٩');
  });

  test('Arabic strings carry no Latin digits', () {
    final ar = Strings.debugTable['ar']!;
    final bad = <String>[];
    for (final e in ar.entries) {
      final rendered = localizeDigits(e.value, 'ar');
      if (_latinDigit.hasMatch(rendered)) bad.add(e.key);
    }
    expect(bad, isEmpty, reason: 'Latin digits in Arabic strings: $bad');
  });

  test('Arabic explanations carry no Latin digits once rendered', () {
    final file = File('assets/questions/i18n/ar.json');
    if (!file.existsSync()) return;
    final map = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    final bad = <String>[];
    for (final e in map.entries) {
      final rendered = localizeDigits('${e.value}', 'ar');
      if (_latinDigit.hasMatch(rendered)) bad.add(e.key);
    }
    expect(bad, isEmpty,
        reason: 'Latin digits in Arabic explanations: ${bad.take(10).toList()}');
  });

  test('glossary Arabic meanings carry no Latin digits', () {
    final file = File('assets/glossary.json');
    if (!file.existsSync()) return;
    final list = jsonDecode(file.readAsStringSync()) as List<dynamic>;
    final bad = <String>[];
    for (final e in list) {
      final ar = '${(e as Map<String, dynamic>)['ar'] ?? ''}';
      if (_latinDigit.hasMatch(localizeDigits(ar, 'ar'))) bad.add('$ar');
    }
    expect(bad, isEmpty, reason: 'Latin digits in glossary Arabic: $bad');
  });
}
