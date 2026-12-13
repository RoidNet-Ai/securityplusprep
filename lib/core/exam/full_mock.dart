import 'dart:math';

import '../config/app_config.dart';
import '../models/question.dart';

/// Builds a full-length mock paper in the published shape of the real exam,
/// not in whatever shape the bank happens to have.
///
/// [weights] are the domain shares printed on the objectives: 16, 24, 19, 27
/// and 14 for SY0-801, in manifest order. Counts are apportioned by largest
/// remainder, so the paper is always exactly [total] questions and each domain
/// gets as close to its published share as whole questions allow.
///
/// If a domain is short of questions the paper is topped up from the rest
/// rather than shipped short: a 70-question paper sold as a full mock is worse
/// than one that leans a little on another domain.
List<Question> buildFullMock({
  required List<QuizCategory> categories,
  required List<Question> all,
  int total = AppConfig.fullMockQuestionCount,
  List<double> weights = AppConfig.domainWeights,
  Random? random,
}) {
  if (all.isEmpty || categories.isEmpty || total <= 0) return const [];
  final rng = random ?? Random();
  final pool = List<Question>.of(all)..shuffle(rng);
  final counts = apportion(total, [
    for (var i = 0; i < categories.length; i++)
      i < weights.length ? weights[i] : 0,
  ]);
  final picked = <Question>[];
  final taken = <String>{};
  for (var i = 0; i < categories.length; i++) {
    final inCategory =
        pool.where((q) => q.categoryId == categories[i].id).toList();
    for (final q in inCategory.take(counts[i])) {
      if (taken.add(q.id)) picked.add(q);
    }
  }
  for (final q in pool) {
    if (picked.length >= total) break;
    if (taken.add(q.id)) picked.add(q);
  }
  picked.shuffle(rng);
  return picked.take(min(total, picked.length)).toList();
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
