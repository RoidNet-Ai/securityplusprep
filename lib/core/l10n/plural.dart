import 'digits.dart';

/// Arabic counts its nouns with the number, so a string that concatenates a
/// number and a fixed noun is wrong at most values even when every digit is
/// right: "1 سؤال" for one, "3 سؤالًا" for three, "11 سؤالًا" for eleven are
/// three different words, not one word with three numbers in front of it.
///
/// The categories are the CLDR ones for Arabic: zero, one, two, few (3-10),
/// many (11-99) and other (100 and up). English and Spanish only need one and
/// other, which is what [pluralCategory] returns for them.
enum ArPlural { zero, one, two, few, many, other }

ArPlural arabicPlural(int n) {
  final a = n.abs();
  if (a == 0) return ArPlural.zero;
  if (a == 1) return ArPlural.one;
  if (a == 2) return ArPlural.two;
  final mod100 = a % 100;
  if (mod100 >= 3 && mod100 <= 10) return ArPlural.few;
  if (mod100 >= 11 && mod100 <= 99) return ArPlural.many;
  return ArPlural.other;
}

/// The category name used to pick a string table variant, e.g.
/// "questionsCount.few".
String pluralCategory(int n, String languageCode) {
  if (languageCode == 'ar') {
    return switch (arabicPlural(n)) {
      ArPlural.zero => 'zero',
      ArPlural.one => 'one',
      ArPlural.two => 'two',
      ArPlural.few => 'few',
      ArPlural.many => 'many',
      ArPlural.other => 'other',
    };
  }
  return n.abs() == 1 ? 'one' : 'other';
}

/// The noun forms for one countable thing, in the languages the app ships.
///
/// Arabic drops the numeral for one and two: "سؤال واحد" and "سؤالان" carry
/// the count in the word itself, and a bare 1 next to a noun reads as the
/// letter alef at phone size.
class CountNoun {
  const CountNoun({
    required this.zeroAr,
    required this.oneAr,
    required this.twoAr,
    required this.fewAr,
    required this.manyAr,
    required this.otherAr,
    required this.oneEn,
    required this.otherEn,
    required this.oneEs,
    required this.otherEs,
  });

  final String zeroAr;
  final String oneAr;
  final String twoAr;
  final String fewAr;
  final String manyAr;
  final String otherAr;
  final String oneEn;
  final String otherEn;
  final String oneEs;
  final String otherEs;

  String form(String category) => switch (category) {
        'zero' => zeroAr,
        'one' => oneAr,
        'two' => twoAr,
        'few' => fewAr,
        'many' => manyAr,
        _ => otherAr,
      };
}

const countQuestions = CountNoun(
  zeroAr: 'لا أسئلة',
  oneAr: 'سؤال واحد',
  twoAr: 'سؤالان',
  fewAr: 'أسئلة',
  manyAr: 'سؤالًا',
  otherAr: 'سؤال',
  oneEn: '1 question',
  otherEn: 'questions',
  oneEs: '1 pregunta',
  otherEs: 'preguntas',
);

const countDays = CountNoun(
  zeroAr: 'لا أيام',
  oneAr: 'يوم واحد',
  twoAr: 'يومان',
  fewAr: 'أيام',
  manyAr: 'يومًا',
  otherAr: 'يوم',
  oneEn: '1 day',
  otherEn: 'days',
  oneEs: '1 día',
  otherEs: 'días',
);

const countMinutes = CountNoun(
  zeroAr: 'لا دقائق',
  oneAr: 'دقيقة واحدة',
  twoAr: 'دقيقتان',
  fewAr: 'دقائق',
  manyAr: 'دقيقة',
  otherAr: 'دقيقة',
  oneEn: '1 minute',
  otherEn: 'minutes',
  oneEs: '1 minuto',
  otherEs: 'minutos',
);

const countSeconds = CountNoun(
  zeroAr: 'لا ثوانٍ',
  oneAr: 'ثانية واحدة',
  twoAr: 'ثانيتان',
  fewAr: 'ثوانٍ',
  manyAr: 'ثانية',
  otherAr: 'ثانية',
  oneEn: '1 second',
  otherEn: 'seconds',
  oneEs: '1 segundo',
  otherEs: 'segundos',
);

/// A count and its noun as one phrase: "3 أسئلة", "سؤال واحد", "11 سؤالًا",
/// "3 questions".
String countPhrase(int n, CountNoun noun, String languageCode) {
  final digits = localizeDigits('$n', languageCode);
  if (languageCode != 'ar') {
    // English and Spanish carry the noun form in their own words: "1
    // question" and "3 questions", not the Arabic forms.
    final singular = n.abs() == 1;
    if (languageCode == 'es') {
      return singular ? noun.oneEs : '$digits ${noun.otherEs}';
    }
    return singular ? noun.oneEn : '$digits ${noun.otherEn}';
  }
  final category = pluralCategory(n, languageCode);
  final form = noun.form(category);
  // Arabic: one and two are carried by the word, the rest take the numeral.
  if (category == 'zero' || category == 'one' || category == 'two') return form;
  return '$digits $form';
}
