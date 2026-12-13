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

/// An IP address or CIDR block is an identifier, not a number: 10.0.0.0/8
/// means nothing in Arabic-Indic digits. It has no letter for the name rule to
/// catch, so it needs its own line in the exception list.
final _technicalLiteral = RegExp(r'\d{1,3}(?:\.\d{1,3}){3}(?:/\d{1,2})?');

bool _isProtected(String run) =>
    _hasLetter.hasMatch(run) || _technicalLiteral.hasMatch(run);

String _convertProse(String s) {
  final buf = StringBuffer();
  final chars = s.split('');
  for (var n = 0; n < chars.length; n++) {
    final c = chars[n];
    final i = _latin.indexOf(c);
    if (i >= 0) {
      buf.write(_arabic[i]);
    } else if (c == '.' && _betweenDigits(chars, n)) {
      // A full stop between two digits is the decimal separator (٫). A full
      // stop anywhere else is the end of a sentence and stays a full stop;
      // converting it made every Arabic sentence end with ٫.
      buf.write('\u066B');
    } else if (c == '%') {
      buf.write('\u066A'); // ٪ Arabic percent sign
    } else {
      buf.write(c);
    }
  }
  return buf.toString();
}

bool _betweenDigits(List<String> chars, int i) {
  if (i == 0 || i == chars.length - 1) return false;
  return _isDigit(chars[i - 1]) && _isDigit(chars[i + 1]);
}

bool _isDigit(String c) => _latin.contains(c) || _arabic.contains(c);

/// ISO 4217 codes, which is the only way to tell "USD 1.15" from "TLS 1.2": the
/// shape is identical, and the difference is whether the three letters name a
/// currency or a protocol. A closed list is the honest test, because a currency
/// code is a closed set and a protocol name is not.
const _currencyCodes = <String>{
  'AED', 'ARS', 'AUD', 'BHD', 'BRL', 'CAD', 'CHF', 'CLP', 'CNY', 'COP', 'CZK',
  'DKK', 'DZD', 'EGP', 'EUR', 'GBP', 'HKD', 'HUF', 'IDR', 'ILS', 'INR', 'IQD',
  'ISK', 'JOD', 'JPY', 'KES', 'KRW', 'KWD', 'LYD', 'MAD', 'MXN', 'MYR', 'NGN',
  'NOK', 'NZD', 'OMR', 'PEN', 'PHP', 'PKR', 'PLN', 'QAR', 'RON', 'RUB', 'SAR',
  'SEK', 'SGD', 'THB', 'TND', 'TRY', 'UAH', 'USD', 'VND', 'ZAR',
};

/// A currency code followed by an amount, as a store formats a price: "USD 1.15".
/// The code is the store's and stays exactly as returned; the amount is ours to
/// present and follows the reader's digits. Rewriting a price into words, or a
/// code into Arabic, is how a paywall ends up disagreeing with the charge.
final _currencyAmount = RegExp(r'\b([A-Z]{3})([ \t]+)(\d+(?:\.\d+)?)\b');

/// True when the match is a currency code and an amount rather than a name.
bool _isCurrencyAmount(RegExpMatch m) => _currencyCodes.contains(m.group(1));

String toArabicDigits(String s) {
  final buf = StringBuffer();
  var last = 0;
  for (final m in _currencyAmount.allMatches(s)) {
    if (!_isCurrencyAmount(m)) continue;
    buf.write(_convertRuns(s.substring(last, m.start)));
    buf.write(m.group(1)!);
    buf.write(m.group(2)!);
    buf.write(_convertProse(m.group(3)!));
    last = m.end;
  }
  buf.write(_convertRuns(s.substring(last)));
  return buf.toString();
}

/// The body of the conversion, before the currency-code rule has had its say.
String _convertRuns(String s) {
  final buf = StringBuffer();
  var last = 0;
  for (final match in _latinRun.allMatches(s)) {
    buf.write(_convertProse(s.substring(last, match.start)));
    final run = match.group(0)!;
    buf.write(_isProtected(run) ? run : _convertProse(run));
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
    s.replaceAllMapped(_latinRun, (m) => _isProtected(m.group(0)!) ? '' : m.group(0)!);

/// Digits for the current language: Arabic-Indic in Arabic, unchanged
/// elsewhere.
String localizeDigits(String s, String languageCode) =>
    languageCode == 'ar' ? toArabicDigits(s) : s;
