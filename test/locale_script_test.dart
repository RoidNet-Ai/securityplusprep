// Each locale's long copy must be written in that locale's script. A guide body
// that was accidentally replaced with another language's text keeps every test
// green, because nothing checks what script a string is in, and it is only
// visible to a reader. That happened once: the English study guides were
// replaced with Arabic text and the suite stayed green.
//
// This is a cheap, narrow guard: English and Spanish copy may not contain Arabic
// letters, and Arabic copy must actually contain Arabic.
import 'package:flutter_test/flutter_test.dart';

import 'package:securityplusprep/core/l10n/strings.dart';

const _longCopyKeys = [
  'guide_d1_body',
  'guide_d2_body',
  'guide_d3_body',
  'guide_d4_body',
  'guide_d5_body',
  'whatsNewBody',
  'disclaimerBody',
];

final _arabicLetter = RegExp(r'[\u0621-\u064A]');

void main() {
  test('English and Spanish long copy carries no Arabic letters', () {
    for (final locale in ['en', 'es']) {
      for (final key in _longCopyKeys) {
        final text = Strings(locale).t(key);
        expect(_arabicLetter.hasMatch(text), isFalse,
            reason: '$locale "$key" contains Arabic letters, so another '
                'language\'s text was pasted into it: "${text.split('\n').first}"');
      }
    }
  });

  test('Arabic long copy is actually Arabic', () {
    for (final key in _longCopyKeys) {
      final text = Strings('ar').t(key);
      final letters = _arabicLetter.allMatches(text).length;
      expect(letters, greaterThan(30),
          reason: 'ar "$key" holds only $letters Arabic letters, so it is not '
              'Arabic copy');
    }
  });
}
