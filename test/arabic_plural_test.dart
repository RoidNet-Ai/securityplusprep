// Arabic inflects a noun with the number in front of it, so a string that
// concatenates a number and a fixed noun is wrong at most values even when
// every digit is right. This is the test that would have caught the hand-rolled
// special case that existed before (a single "one-day streak" string patched by
// hand while the other numbers stayed wrong).
//
// The counts are the ones that matter: zero, one, two, three, ten, eleven,
// ninety-nine, a hundred, and a hundred and three, which behaves like three.
import 'package:flutter_test/flutter_test.dart';

import 'package:securityplusprep/core/l10n/plural.dart';
import 'package:securityplusprep/core/l10n/strings.dart';

void main() {
  test('the categories follow the Arabic counting rule', () {
    expect(pluralCategory(0, 'ar'), 'zero');
    expect(pluralCategory(1, 'ar'), 'one');
    expect(pluralCategory(2, 'ar'), 'two');
    expect(pluralCategory(3, 'ar'), 'few');
    expect(pluralCategory(10, 'ar'), 'few');
    expect(pluralCategory(11, 'ar'), 'many');
    expect(pluralCategory(99, 'ar'), 'many');
    expect(pluralCategory(100, 'ar'), 'other');
    expect(pluralCategory(101, 'ar'), 'other');
    expect(pluralCategory(102, 'ar'), 'other');
    expect(pluralCategory(103, 'ar'), 'few');
    expect(pluralCategory(111, 'ar'), 'many');
  });

  test('English and Spanish only need one and other', () {
    expect(pluralCategory(1, 'en'), 'one');
    expect(pluralCategory(2, 'en'), 'other');
    expect(pluralCategory(0, 'es'), 'other');
  });

  test('a question count reads correctly at every value', () {
    // One and two drop the numeral: a lone ١ at phone size reads as the letter
    // alef, and the dual form already says two.
    expect(countPhrase(0, countQuestions, 'ar'), 'لا أسئلة');
    expect(countPhrase(1, countQuestions, 'ar'), 'سؤال واحد');
    expect(countPhrase(2, countQuestions, 'ar'), 'سؤالان');
    expect(countPhrase(3, countQuestions, 'ar'), '٣ أسئلة');
    expect(countPhrase(10, countQuestions, 'ar'), '١٠ أسئلة');
    expect(countPhrase(11, countQuestions, 'ar'), '١١ سؤالًا');
    expect(countPhrase(99, countQuestions, 'ar'), '٩٩ سؤالًا');
    expect(countPhrase(100, countQuestions, 'ar'), '١٠٠ سؤال');
    // Only the number one is one: a remainder of one inside a hundred is not,
    // and neither is a remainder of two the dual. 101 is other, 102 is other,
    // 103 is few.
    expect(countPhrase(101, countQuestions, 'ar'), '١٠١ سؤال');
    expect(countPhrase(102, countQuestions, 'ar'), '١٠٢ سؤال');
    expect(countPhrase(103, countQuestions, 'ar'), '١٠٣ أسئلة');
  });

  test('days and minutes inflect too', () {
    expect(countPhrase(1, countDays, 'ar'), 'يوم واحد');
    expect(countPhrase(2, countDays, 'ar'), 'يومان');
    expect(countPhrase(3, countDays, 'ar'), '٣ أيام');
    expect(countPhrase(11, countDays, 'ar'), '١١ يومًا');
    expect(countPhrase(30, countDays, 'ar'), '٣٠ يومًا');
    expect(countPhrase(1, countMinutes, 'ar'), 'دقيقة واحدة');
    expect(countPhrase(2, countMinutes, 'ar'), 'دقيقتان');
    expect(countPhrase(5, countMinutes, 'ar'), '٥ دقائق');
    expect(countPhrase(45, countMinutes, 'ar'), '٤٥ دقيقة');
  });

  test('the Arabic table takes the count as an inflected phrase', () {
    // The table holds the sentence; the count arrives already carrying its
    // noun, so the sentence never has to know how Arabic counts.
    final ar = Strings('ar');
    String q(int n) => countPhrase(n, countQuestions, 'ar');
    expect(ar.t('questionsCount', {'q': q(1)}), 'سؤال واحد');
    expect(ar.t('questionsCount', {'q': q(3)}), '٣ أسئلة');
    expect(ar.t('questionsCount', {'q': q(11)}), '١١ سؤالًا');
    expect(ar.t('questionsCount', {'q': q(100)}), '١٠٠ سؤال');
    expect(ar.t('examMinutes', {'q': countPhrase(45, countMinutes, 'ar')}),
        'نحو ٤٥ دقيقة');
    expect(ar.t('settingsDailyGoalSub', {'q': q(3)}), '٣ أسئلة يوميًا');
    expect(ar.t('practiceTileSub', {'q': q(11), 'n': '11', 'a': '2', 'm': '1'}),
        '١١ سؤالًا  ·  أُنجز ٢/١١  ·  ١ خاطئة');
    expect(ar.t('homeOfBank', {'done': '40', 'q': q(400)}),
        'أجبت عن ٤٠ من ٤٠٠ سؤال');
    // English takes the same argument the call sites pass. This test used to
    // pass {n} because the English template said {n}, which is exactly how the
    // screen came to render "{n} questions": the test agreed with the template
    // instead of with the caller.
    expect(Strings('en').t('questionsCount', {'q': countPhrase(3, countQuestions, 'en')}),
        '3 questions');
  });

  test('English keeps its own forms', () {
    expect(countPhrase(1, countQuestions, 'en'), '1 question');
    expect(countPhrase(3, countQuestions, 'en'), '3 questions');
  });
}
