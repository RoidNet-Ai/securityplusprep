/// Arabic-Indic numerals. The fleet rule: any numeral a user reads in the
/// Arabic UI is written ٠١٢٣٤٥٦٧٨٩, with ٫ as the decimal separator.
/// English and Spanish keep Latin digits.
const _latin = '0123456789';
const _arabic = '٠١٢٣٤٥٦٧٨٩';

String toArabicDigits(String s) {
  final buf = StringBuffer();
  for (final rune in s.runes) {
    final c = String.fromCharCode(rune);
    final i = _latin.indexOf(c);
    if (i >= 0) {
      buf.write(_arabic[i]);
    } else if (c == '.') {
      buf.write('\u066B'); // ٫ Arabic decimal separator
    } else if (c == '%') {
      buf.write('\u066A'); // ٪ Arabic percent sign
    } else {
      buf.write(c);
    }
  }
  return buf.toString();
}

/// Digits for the current language: Arabic-Indic in Arabic, unchanged
/// elsewhere.
String localizeDigits(String s, String languageCode) =>
    languageCode == 'ar' ? toArabicDigits(s) : s;
