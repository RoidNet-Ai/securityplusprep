/// Arabic-Indic numerals. The fleet rule: any numeral a user reads in the
/// Arabic UI is written ٠١٢٣٤٥٦٧٨٩, with ٫ as the decimal separator.
/// English and Spanish keep Latin digits.
///
/// The rule is about Arabic prose, not about names. A numeral inside a Latin
/// name stays exactly as written: SHA-256, TLS 1.2, 802.1X, IPv4, Base64. A
/// candidate types SHA-256 into a search box and meets it on the exam paper,
/// so rendering it SHA-٢٥٦ makes the app look translated and breaks the one
/// thing the explanation is for. Everything outside a Latin name converts.
const _latin = '0123456789';
const _arabic = '٠١٢٣٤٥٦٧٨٩';

/// A run of space-separated tokens made only of Latin letters, digits and the
/// punctuation names carry. "TLS 1.2" is one run; so is "SHA-256" and
/// "802.1X". Arabic letters break a run, which is what keeps prose numerals
/// outside it.
final _latinRun =
    RegExp(r'[A-Za-z0-9][A-Za-z0-9\-._/+]*(?:[ \t]+[A-Za-z0-9][A-Za-z0-9\-._/+]*)*');
final _hasLetter = RegExp(r'[A-Za-z]');

String _convertProse(String s) {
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

String toArabicDigits(String s) {
  final buf = StringBuffer();
  var last = 0;
  for (final match in _latinRun.allMatches(s)) {
    buf.write(_convertProse(s.substring(last, match.start)));
    final run = match.group(0)!;
    buf.write(_hasLetter.hasMatch(run) ? run : _convertProse(run));
    last = match.end;
  }
  buf.write(_convertProse(s.substring(last)));
  return buf.toString();
}

/// [s] with every Latin name removed, so a test can ask whether a Latin digit
/// is left over outside a name. Uses the same definition of a name as the
/// converter, which is the point: a test with its own idea of a name can pass
/// while the app renders something else.
String withoutLatinNames(String s) =>
    s.replaceAllMapped(_latinRun, (m) => _hasLetter.hasMatch(m.group(0)!) ? ' ' : m.group(0)!);

/// Digits for the current language: Arabic-Indic in Arabic, unchanged
/// elsewhere.
String localizeDigits(String s, String languageCode) =>
    languageCode == 'ar' ? toArabicDigits(s) : s;
