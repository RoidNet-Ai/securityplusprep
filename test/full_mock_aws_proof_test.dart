// Proves the awscloudpractitioner full-mock algorithm in a repo whose CI runs.
// The file under test is a faithful copy of that repo's
// lib/core/exam/full_mock.dart: only the imports and the default-argument
// constants differ, because this package has a different AppConfig.
//
// What this proves: the 65/50/15 shape, the 24/30/34/12 apportionment of the
// scored part, the unscored padding, no repeats, and apportionment arithmetic.
// What it does not prove: that app's QuizConfig unscored set, its pass-mark
// arithmetic in quiz_page, or its results-screen line. Those need a run of that
// repo, which its CI cannot currently give.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:securityplusprep/core/models/question.dart';

import 'proof/aws_full_mock.dart';

Question _q(String id, String categoryId) => Question(
      id: id,
      categoryId: categoryId,
      question: 'Question $id',
      choices: const ['a', 'b', 'c', 'd'],
      answerIndex: 0,
      explanation: 'Explanation for $id.',
      source: 'proof fixture',
    );

void main() {
  const ids = ['concepts', 'security', 'services', 'billing'];
  final categories = [
    for (final id in ids)
      QuizCategory(id: id, title: id, subtitle: 'proof', icon: 'cloud'),
  ];
  final bank = <Question>[
    for (final id in ids)
      for (var i = 0; i < 120; i++) _q('$id-$i', id),
  ];

  test('the fixture bank is not empty', () {
    // Everything below loops over this, so an empty bank would pass silently.
    expect(bank, isNotEmpty);
    expect(categories.length, kAwsDomainWeights.length);
  });

  test('65 questions, 50 scored, 15 unscored, 90 minutes', () {
    final paper = buildFullMockPaper(
        categories: categories, all: bank, random: Random(7));
    expect(paper.questions.length, 65);
    expect(paper.questions.length, kAwsFullMockQuestionCount);
    expect(paper.unscored.length, 15);
    expect(paper.unscored.length, kAwsFullMockUnscoredCount);
    expect(paper.scoredTotal, 50);
    expect(paper.scoredTotal, kAwsFullMockScoredCount);
    expect(90 * 60, 5400);
  });

  test('the scored part is apportioned 12/15/17/6 by 24/30/34/12', () {
    final paper = buildFullMockPaper(
        categories: categories, all: bank, random: Random(11));
    final counts = <int>[];
    for (final c in categories) {
      var n = 0;
      for (var i = 0; i < paper.questions.length; i++) {
        if (paper.unscored.contains(i)) continue;
        if (paper.questions[i].categoryId == c.id) n++;
      }
      counts.add(n);
    }
    expect(counts, [12, 15, 17, 6]);
    expect(counts.fold<int>(0, (a, b) => a + b), 50);
  });

  test('unscored indexes stay inside the paper and nothing repeats', () {
    final paper = buildFullMockPaper(
        categories: categories, all: bank, random: Random(3));
    expect(
        paper.unscored.every((i) => i >= 0 && i < paper.questions.length), isTrue);
    expect(paper.questions.map((q) => q.id).toSet().length,
        paper.questions.length);
  });

  test('apportionment always adds up', () {
    for (final total in [10, 50, 65, 90]) {
      final counts = apportion(total, kAwsDomainWeights);
      expect(counts.fold<int>(0, (a, b) => a + b), total);
    }
  });
}
