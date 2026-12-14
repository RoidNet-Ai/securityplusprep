// The near-duplicate measure, kept out of the test file so a scan can run the
// same rule over the bank and print what it found. A threshold cannot see what a
// reader can: the gate tells you a pair exists, this tells you which pair, in
// words, so somebody can read it before anything is merged.
//
// Pure Dart with no Flutter import, so `dart run tool/dup_scan.dart` works.
import 'dart:convert';
import 'dart:io';

/// Function words carry no subject matter, so they are dropped before the
/// comparison: two stems that share only "the" and "what" are not duplicates.
const stopWords = <String>{
  'a', 'an', 'and', 'are', 'as', 'at', 'be', 'by', 'can', 'could', 'do', 'does',
  'for', 'from', 'has', 'have', 'how', 'in', 'is', 'it', 'its', 'may', 'most',
  'must', 'of', 'on', 'or', 'should', 'that', 'the', 'their', 'them', 'then',
  'there', 'these', 'they', 'this', 'to', 'was', 'what', 'when', 'which',
  'while', 'who', 'why', 'will', 'with', 'would', 'you', 'your',
};

/// Lower case, hyphens and apostrophes read as word breaks, punctuation dropped.
String normalise(String stem) => stem
    .toLowerCase()
    .replaceAll(RegExp(r"[-']"), ' ')
    .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

/// The content words of a stem, in the order they appear.
List<String> contentWords(String stem) => normalise(stem)
    .split(' ')
    .where((w) => w.isNotEmpty && !stopWords.contains(w))
    .toList();

/// The stem with every number replaced, so the same arithmetic wearing different
/// numbers collapses onto one key. The family gate uses the same rule.
String maskedStem(String stem) => normalise(stem)
    .replaceAll(RegExp(r'\d[\d,.]*\d|\d'), '#')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

/// Share of the shorter stem's content words that the other one also has.
double containment(Set<String> a, Set<String> b) {
  if (a.isEmpty || b.isEmpty) return 0;
  final small = a.length <= b.length ? a : b;
  final large = a.length <= b.length ? b : a;
  final shared = small.where(large.contains).length;
  return shared / small.length;
}

/// Character-level similarity of the two normalised strings: 1 - distance/length.
double charRatio(String a, String b) {
  if (a == b) return 1;
  if (a.isEmpty || b.isEmpty) return 0;
  final prev = List<int>.generate(b.length + 1, (i) => i);
  final cur = List<int>.filled(b.length + 1, 0);
  for (var i = 1; i <= a.length; i++) {
    cur[0] = i;
    for (var j = 1; j <= b.length; j++) {
      final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
      var best = prev[j] + 1;
      if (cur[j - 1] + 1 < best) best = cur[j - 1] + 1;
      if (prev[j - 1] + cost < best) best = prev[j - 1] + cost;
      cur[j] = best;
    }
    for (var j = 0; j <= b.length; j++) {
      prev[j] = cur[j];
    }
  }
  final distance = prev[b.length];
  final longest = a.length > b.length ? a.length : b.length;
  return 1 - distance / longest;
}

/// One question as the measure sees it: the stem, and the text of the correct
/// answer. The answer is what separates one question written twice from two
/// questions that happen to be worded alike.
class QuestionRow {
  QuestionRow(this.id, this.stem, this.answer);
  final String id;
  final String stem;
  final String answer;
}

/// Pairs the measure flags that a person has read and kept, with the reason. The
/// gate is strict on purpose, so a false positive has to be written down here
/// rather than absorbed by loosening a threshold that also catches real copies.
/// Every entry has to be a pair the measure still flags, which the test checks, so
/// an entry cannot quietly outlive the pair it excused.
const keptAfterReading = <String, String>{
  'aw-c-0168|aw-v-030': 'different questions: one defines the framework, the other '
      'asks how many pillars it has. The answer "Six" is contained in the '
      'definition\'s list of pillars by construction, so the answer test alone '
      'cannot separate them.',
};

/// The key a pair is looked up by in [keptAfterReading], order-independent.
String pairKey(String a, String b) => a.compareTo(b) < 0 ? '$a|$b' : '$b|$a';

/// One flagged pair: two ids and the measures that flagged them.
class DuplicatePair {
  DuplicatePair(this.a, this.b, this.containment, this.ratio, this.answerFit);
  final String a;
  final String b;
  final double containment;
  final double ratio;
  final double answerFit;
  @override
  String toString() => '$a / $b  containment ${containment.toStringAsFixed(2)} '
      'ratio ${ratio.toStringAsFixed(2)} answer ${answerFit.toStringAsFixed(2)}';
}

/// Pairs that are one question written twice.
///
/// A pair counts when all three hold:
///   - the wording is nearly the same: containment at least [containmentFloor]
///     and character ratio at least [ratioFloor];
///   - the correct answers say the same thing: answer containment at least
///     [answerFloor];
///   - the masked stems differ, because the same stem with different numbers is
///     the template family gate's business and that gate allows two of them.
///
/// The answer test is not decoration. Without it the measure flags every pair of
/// definition items that share a shape: "What is Amazon EC2?" and "What is Amazon
/// ECR?" reach a character ratio of 0.94 and are two different services. With it,
/// the pair that asks the same question twice ("Which tool estimates the cost of
/// a planned architecture?" twice, both answering AWS Pricing Calculator) is
/// caught and the pair that names two services is not.
///
/// Candidate pairs come from an inverted index over content words, so every pair
/// sharing a word is examined rather than every pair in the bank.
///
/// [honourKept] is false only in the test that checks every kept entry still
/// describes a pair this measure flags, so an exception cannot outlive the pair it
/// excused and quietly widen the gate.
List<DuplicatePair> nearDuplicates(
  List<QuestionRow> rows, {
  double containmentFloor = 0.9,
  double ratioFloor = 0.65,
  double answerFloor = 0.8,
  bool honourKept = true,
}) {
  final words = <String, Set<String>>{};
  final answers = <String, Set<String>>{};
  final masked = <String, String>{};
  final flat = <String, String>{};
  for (final row in rows) {
    words[row.id] = contentWords(row.stem).toSet();
    answers[row.id] = contentWords(row.answer).toSet();
    masked[row.id] = maskedStem(row.stem);
    flat[row.id] = normalise(row.stem);
  }

  final index = <String, List<String>>{};
  for (final id in flat.keys) {
    for (final w in words[id]!) {
      (index[w] ??= <String>[]).add(id);
    }
  }

  final seen = <String>{};
  final out = <DuplicatePair>[];
  for (final ids in index.values) {
    for (var i = 0; i < ids.length; i++) {
      for (var j = i + 1; j < ids.length; j++) {
        final a = ids[i];
        final b = ids[j];
        final key = pairKey(a, b);
        if (!seen.add(key)) continue;
        if (masked[a] == masked[b]) continue;
        if (keptAfterReading.containsKey(key) && honourKept) continue;
        final c = containment(words[a]!, words[b]!);
        if (c < containmentFloor) continue;
        final r = charRatio(flat[a]!, flat[b]!);
        if (r < ratioFloor) continue;
        final fit = containment(answers[a]!, answers[b]!);
        if (fit < answerFloor) continue;
        out.add(DuplicatePair(a, b, c, r, fit));
      }
    }
  }
  out.sort((x, y) => y.ratio.compareTo(x.ratio));
  return out;
}

/// Every question in the bank, as the measure sees it, in file order.
List<QuestionRow> readBank([String dir = 'assets/questions']) {
  final rows = <QuestionRow>[];
  for (final row in readBankFull(dir).values) {
    // This bank holds three item shapes: a single is a choice list with one
    // answer, a sequence is ordered choices with no answer index, and a match is
    // a list of pairs. Only the single has a correct choice to compare, so the
    // others are skipped here rather than being read as if they had one.
    final choices = row['choices'] as List?;
    final answer = row['answer'];
    if (choices == null || answer is! int || answer >= choices.length) continue;
    rows.add(QuestionRow(row['id'] as String, row['q'] as String,
        '${choices[answer]}'));
  }
  return rows;
}

/// The whole question by id, so a reader can judge a flagged pair without a lookup.
Map<String, Map<String, dynamic>> readBankFull([String dir = 'assets/questions']) {
  final out = <String, Map<String, dynamic>>{};
  for (final file in Directory(dir).listSync()) {
    if (file is! File || !file.path.endsWith('.json')) continue;
    if (file.path.endsWith('manifest.json')) continue;
    final data = jsonDecode(file.readAsStringSync());
    final list = data is List ? data : (data as Map)['questions'] as List;
    for (final row in list.cast<Map<String, dynamic>>()) {
      out[row['id'] as String] = row;
    }
  }
  return out;
}
