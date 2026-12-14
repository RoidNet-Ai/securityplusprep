// Every place the app turns a number into something a person reads, in one
// list, each one asserted to come out in Arabic-Indic digits in Arabic.
//
// This is the test that would have caught "1m 35s": that line was not a string
// table entry, it was a formatter in the results page that never called the
// converter, on a screen no rendered-text walk visits. A walk only covers the
// screens it walks; an inventory covers the formatters wherever they are used.
//
// The exemption is named once, at the bottom: English content keeps Latin
// digits, and that is correct rather than a gap. It is not detected by looking
// at a string's language and it is not a list of allowed strings, because both
// drift.
import 'package:flutter_test/flutter_test.dart';
import 'package:securityplusprep/core/l10n/digits.dart';
import 'package:securityplusprep/core/l10n/money.dart';
import 'package:securityplusprep/core/l10n/plural.dart';
import 'package:securityplusprep/core/l10n/strings.dart';

final _ascii = RegExp(r'[0-9]');
final _arabicIndic = RegExp(r'[\u0660-\u0669]');

void main() {
  test('every number formatter writes Arabic-Indic digits in Arabic', () {
    final s = Strings('ar');
    // name -> the text the app would show, in Arabic, for a number.
    final formatters = <String, String Function()>{
      'digit converter': () => localizeDigits('83', 'ar'),
      'prose converter': () => toArabicDigits('المنفذ 443'),
      'counted noun': () => countPhrase(3, countQuestions, 'ar'),
      'counted minutes': () => countPhrase(11, countMinutes, 'ar'),
      'counted seconds': () => countPhrase(35, countSeconds, 'ar'),
      'duration': () => [
            countPhrase(1, countMinutes, 'ar'),
            countPhrase(35, countSeconds, 'ar'),
          ].join(' و'),
      'money': () => formatMoney(1.15, 'USD', 'ar'),
      'approximate money': () => formatMoney(1.15, 'USD', 'ar', approximate: true),
      'score fraction': () => s.t('resultsScore', {'correct': '7', 'total': '12'}),
      'percentage': () => s.t('resultsPct', {'pct': '83'}),
      'question counter': () => s.t('questionOf', {'current': '5', 'total': '18'}),
      // The Arabic table takes the counted noun as a second argument beside the
      // numeral, so the phrase is inflected for the number; both arrive here
      // the way the call sites pass them.
      'daily goal line': () => s.t('settingsDailyGoalSub', {
            'n': '25',
            'q': countPhrase(25, countQuestions, 'ar'),
          }),
      'practice tile': () => s.t('practiceTileSub', {
            'n': '40',
            'a': '12',
            'm': '3',
            'q': countPhrase(40, countQuestions, 'ar'),
          }),
      'goal plan': () => s.t('goalPlan', {
            'n': '25',
            'total': '2179',
            'days': '87',
            'q': countPhrase(25, countQuestions, 'ar'),
            'd': countPhrase(87, countDays, 'ar'),
          }),
    };
    expect(formatters.length, greaterThanOrEqualTo(12),
        reason: 'the inventory shrank; a formatter was dropped from this list '
            'rather than fixed');

    final offenders = <String>[];
    for (final entry in formatters.entries) {
      final text = entry.value();
      expect(text.trim(), isNotEmpty, reason: '${entry.key} produced nothing');
      expect(_arabicIndic.hasMatch(text), isTrue,
          reason: '${entry.key} produced "$text", which holds no Arabic-Indic '
              'digit, so the number in it was never converted');
      if (_ascii.hasMatch(text)) {
        offenders.add('${entry.key}: "$text"');
      }
    }
    expect(offenders, isEmpty,
        reason: 'these formatters write Latin digits into an Arabic screen:\n'
            '${offenders.join('\n')}');
  });

  test('the exemption is named here, once: English content keeps Latin digits',
      () {
    // A question stem, an option and a citation are content, and a technical
    // number in them is written as the material writes it. That is correct, so
    // this asserts it rather than treating it as a gap.
    const content = 'The server listens on TCP 443 and the CA is NIST SP 800-88.';
    expect(toArabicDigits(content), content,
        reason: 'a technical number inside English content must keep its own '
            'digits and its own names');
    expect(localizeDigits('83', 'en'), '83');
    expect(localizeDigits('83', 'es'), '83');
  });
}
