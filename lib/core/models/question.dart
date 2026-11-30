import 'dart:math';

/// Question bank data models. The bank ships as offline JSON assets:
/// a manifest listing categories, and one JSON file per category.
/// Item type: single-answer multiple choice ('mcq'), drag-to-order
/// ('sequence', choices are authored in correct order) or pair matching
/// ('match', [pairs] holds [left, right] rows in correct pairing).
class Question {
  const Question({
    required this.id,
    required this.categoryId,
    required this.question,
    required this.choices,
    required this.answerIndex,
    required this.explanation,
    required this.source,
    this.type = 'mcq',
    this.pairs = const [],
    this.sample = false,
  });

  final String id;
  final String categoryId;
  final String question;
  final List<String> choices;
  final int answerIndex;
  final String explanation;
  final String type;

  /// For 'match' items: [left, right] rows in the correct pairing.
  final List<List<String>> pairs;

  /// Human-readable source reference, e.g. "49 CFR §395.3(a)".
  final String source;

  /// True for the small dev fixture shipped before the full bank is ready.
  final bool sample;

  /// True when [sel] is the right answer: mcq compares the single picked
  /// index, sequence wants the authored order restored ([0,1,2...]) and
  /// match wants every left row paired with its authored right row.
  bool isCorrect(List<int> sel) {
    if (type == 'sequence') {
      if (sel.length != choices.length) return false;
      for (var i = 0; i < sel.length; i++) {
        if (sel[i] != i) return false;
      }
      return true;
    }
    if (type == 'match') {
      if (sel.length != pairs.length) return false;
      for (var i = 0; i < sel.length; i++) {
        if (sel[i] != i) return false;
      }
      return true;
    }
    return sel.length == 1 && sel[0] == answerIndex;
  }

  /// The correct answer as display text for review screens.
  String get correctAnswerText {
    if (type == 'sequence') return choices.join(' -> ');
    if (type == 'match') return pairs.map((p) => '${p[0]}: ${p[1]}').join('; ');
    return choices[answerIndex];
  }

  /// Copy with the answer choices in random order (answerIndex remapped).
  /// Questions whose choices refer to each other ("all of the above",
  /// "both", "none of these") keep their authored order. Sequence and
  /// match items keep authored order; the quiz UI shuffles at render time.
  Question shuffled(Random rnd) {
    if (type != 'mcq') return this;
    final linked = RegExp(r'\b(above|both|none of|all of|neither)\b',
        caseSensitive: false);
    if (choices.any((c) => linked.hasMatch(c))) return this;
    final order = List<int>.generate(choices.length, (i) => i)..shuffle(rnd);
    return Question(
      id: id,
      categoryId: categoryId,
      question: question,
      choices: [for (final i in order) choices[i]],
      answerIndex: order.indexOf(answerIndex),
      explanation: explanation,
      source: source,
      sample: sample,
    );
  }

  factory Question.fromJson(String categoryId, Map<String, dynamic> json) {
    return Question(
      id: json['id'] as String,
      categoryId: categoryId,
      question: json['q'] as String,
      choices: (json['choices'] as List<dynamic>? ?? const []).cast<String>(),
      answerIndex: json['answer'] as int? ?? 0,
      explanation: json['explanation'] as String,
      source: json['source'] as String,
      type: json['type'] as String? ?? 'mcq',
      pairs: [
        for (final p in (json['pairs'] as List<dynamic>? ?? const []))
          (p as List<dynamic>).cast<String>()
      ],
      sample: json['sample'] as bool? ?? false,
    );
  }
}

class QuizCategory {
  const QuizCategory({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    this.endorsement = false,
  });

  final String id;
  final String title;
  final String subtitle;

  /// Material icon name, mapped in the UI layer.
  final String icon;

  /// True for endorsement categories (Air Brakes is a restriction removal,
  /// the rest are endorsements); false for the core required tests.
  final bool endorsement;

  factory QuizCategory.fromJson(Map<String, dynamic> json) {
    return QuizCategory(
      id: json['id'] as String,
      title: json['title'] as String,
      subtitle: json['subtitle'] as String,
      icon: json['icon'] as String? ?? 'school',
      endorsement: json['endorsement'] as bool? ?? false,
    );
  }
}
