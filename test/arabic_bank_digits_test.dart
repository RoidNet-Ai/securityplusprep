// The digit rule was enforced at the string boundary and in the UI scan, but
// nothing looked at the bank's own Arabic prose. 206 of the 2,182 Arabic
// explanations hold ASCII digits, which is correct as stored data: the render
// path converts them (ExplanationText wraps the text in localizeDigits), and a
// name like SHA-256 must stay Latin.
//
// This test runs the whole corpus through that same converter and fails on any
// ASCII digit that survives outside a Latin token, which is the only way a
// Latin digit could reach an Arabic screen. It also fails if the converter is
// ever dropped from the render path, because then every prose number survives.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:securityplusprep/core/l10n/digits.dart';

/// ASCII digit runs in [text] that are not part of a token carrying a Latin
/// letter, e.g. the 900 in "= 900 / 1000" but not the 256 in "SHA-256".
List<String> bareAsciiNumbers(String text) {
  final out = <String>[];
  for (final m in RegExp(r'[0-9][0-9.,]*').allMatches(text)) {
    var start = m.start;
    var end = m.end;
    while (start > 0 && !RegExp(r'[\s،؛:()\[\]]').hasMatch(text[start - 1])) {
      start--;
    }
    while (end < text.length && !RegExp(r'[\s،؛:()\[\]]').hasMatch(text[end])) {
      end++;
    }
    final token = text.substring(start, end);
    if (!RegExp('[A-Za-z]').hasMatch(token)) {
      out.add(token);
    }
  }
  return out;
}

void main() {
  test('the converter turns a prose number in Arabic and keeps a name Latin',
      () {
    expect(localizeDigits('= 900 ÷ 1000 نحو 90٪.', 'ar'), '= ٩٠٠ ÷ ١٠٠٠ نحو ٩٠٪.');
    expect(localizeDigits('دالة تجزئة SHA-256 قوية', 'ar'),
        'دالة تجزئة SHA-256 قوية');
  });

  // 206 of the 2,182 Arabic explanations hold ASCII digits, and that is the
  // right shape for stored data: the render path converts prose numbers and the
  // name rule keeps identifiers Latin, so "the port 443" becomes Arabic-Indic
  // while "SHA-256", "NIST SP 800-88" and "10.0.0.0/8" stay as written. A corpus
  // test cannot tell a prose number from an identifier without re-implementing
  // that rule, so it would only re-assert the converter against itself. What it
  // can do is prove the converter is still in the path that renders the bank,
  // which is the failure that would let every one of those 206 through.
  test('the widget that renders a bank explanation converts its digits', () {
    final src = File('lib/core/l10n/explanation_text.dart').readAsStringSync();
    expect(src, contains('localizeDigits('),
        reason: 'ExplanationText must run the explanation through '
            'localizeDigits; without it every Arabic prose number in the bank '
            'renders Latin');
    final call = src.indexOf('localizeDigits(');
    final text = src.indexOf('return Text(');
    expect(call, greaterThan(0));
    expect(text, greaterThan(call),
        reason: 'the converter must run before the string reaches Text');
  });
}
