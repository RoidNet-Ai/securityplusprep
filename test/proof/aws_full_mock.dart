import 'dart:math';

import 'package:securityplusprep/core/models/question.dart';

// The AWS app's numbers, copied here because this fixture lives in another
// package. The function bodies below are unchanged from
// awscloudpractitioner lib/core/exam/full_mock.dart at commit b89960e.
const int kAwsFullMockQuestionCount = 65;
const int kAwsFullMockScoredCount = 50;
const int kAwsFullMockUnscoredCount = 15;
const List<double> kAwsDomainWeights = [0.24, 0.30, 0.34, 0.12];

/// One full-length paper: the questions in the order they will be shown, plus
/// the indexes that do not count toward the score.
class FullMockPaper {
  const FullMockPaper({required this.questions, required this.unscored});

  final List<Question> questions;

  /// Indexes into [questions] that are unscored. On the real AWS exam 15 of
  /// the 65 questions do not count and are never identified, so the app must
  /// not mark them either: the student sits 65 and is scored on 50.
  final Set<int> unscored;

  int get scoredTotal => questions.length - unscored.length;
}

/// Builds a full-length mock in the published shape of the real exam.
///
/// [weights] are the domain shares of the scored content in manifest order:
/// 24, 30, 34 and 12 for CLF-C02. Scored questions are apportioned by largest
/// remainder; the unscored padding is added on top, as AWS describes it.
FullMockPaper buildFullMockPaper({
  required List<QuizCategory> categories,
  required List<Question> all,
  int total = kAwsFullMockQuestionCount,
  int unscoredCount = kAwsFullMockUnscoredCount,
  List<double> weights = kAwsDomainWeights,
  Random? random,
}) {
  if (all.isEmpty || categories.isEmpty || total <= 0) {
    return const FullMockPaper(questions: [], unscored: {});
  }
  final rng = random ?? Random();
  final scoredTarget = max(0, total - unscoredCount);
  final pool = List<Question>.of(all)..shuffle(rng);
  final counts = apportion(scoredTarget, [
    for (var i = 0; i < categories.length; i++)
      i < weights.length ? weights[i] : 0,
  ]);
  final scored = <Question>[];
  final taken = <String>{};
  for (var i = 0; i < categories.length; i++) {
    final inCategory =
        pool.where((q) => q.categoryId == categories[i].id).toList();
    for (final q in inCategory.take(counts[i])) {
      if (scored.length >= scoredTarget) break;
      if (taken.add(q.id)) scored.add(q);
    }
  }
  // The padding AWS adds on top of the scored content: questions that do not
  // count and are never marked. Filled from whatever the domains did not use,
  // so the scored part keeps its published split.
  final padding = <Question>[];
  for (final q in pool) {
    if (padding.length >= unscoredCount) break;
    if (taken.add(q.id)) padding.add(q);
  }
  final paper = <(Question, bool)>[
    for (final q in scored) (q, false),
    for (final q in padding) (q, true),
  ]..shuffle(rng);
  final questions = [for (final e in paper) e.$1];
  final unscored = <int>{
    for (var i = 0; i < paper.length; i++)
      if (paper[i].$2) i,
  };
  return FullMockPaper(questions: questions, unscored: unscored);
}

/// Largest-remainder apportionment of [total] whole items across [weights].
List<int> apportion(int total, List<double> weights) {
  if (weights.isEmpty || total <= 0) return List<int>.filled(weights.length, 0);
  final sum = weights.fold<double>(0, (a, b) => a + b);
  if (sum <= 0) return List<int>.filled(weights.length, 0);
  final exact = [for (final w in weights) total * w / sum];
  final out = [for (final e in exact) e.floor()];
  var left = total - out.fold<int>(0, (a, b) => a + b);
  final order = List<int>.generate(weights.length, (i) => i)
    ..sort((a, b) => (exact[b] - exact[b].floor())
        .compareTo(exact[a] - exact[a].floor()));
  for (var i = 0; left > 0; i = (i + 1) % order.length, left--) {
    out[order[i]]++;
  }
  return out;
}
