// The full-length mock is the only paper in the app that claims the shape of
// the real exam, so the shape is asserted here rather than trusted: the count,
// the clock, the domain split and the absence of repeats.
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:securityplusprep/core/config/app_config.dart';
import 'package:securityplusprep/core/exam/full_mock.dart';
import 'package:securityplusprep/core/models/question.dart';

void main() {
  final manifest =
      json.decode(File('assets/questions/manifest.json').readAsStringSync())
          as Map<String, dynamic>;
  final categories = [
    for (final c in manifest['categories']) QuizCategory.fromJson(c as Map<String, dynamic>),
  ];
  final bank = <Question>[];
  for (final c in categories) {
    final data = json.decode(
            File('assets/questions/${c.id}.json').readAsStringSync())
        as Map<String, dynamic>;
    for (final q in data['questions']) {
      bank.add(Question.fromJson(c.id, q as Map<String, dynamic>));
    }
  }

  test('the bank and the manifest are not empty', () {
    // Everything below loops over these, so an empty one would make the whole
    // file pass without checking anything.
    expect(bank, isNotEmpty, reason: 'the question bank is empty');
    expect(categories.length, AppConfig.domainWeights.length,
        reason: 'the manifest does not have one category per domain weight');
  });

  test('the full mock is 90 questions in 90 minutes', () {
    final paper = buildFullMock(
        categories: categories, all: bank, random: Random(7));
    expect(paper.length, AppConfig.fullMockQuestionCount);
    expect(paper.length, 90);
    expect(AppConfig.fullMockDurationSec, 90 * 60);
  });

  test('the domains follow the published 16/24/19/27/14 split', () {
    final paper = buildFullMock(
        categories: categories, all: bank, random: Random(11));
    final counts = [
      for (final c in categories) paper.where((q) => q.categoryId == c.id).length,
    ];
    expect(counts, [14, 22, 17, 24, 13]);
    expect(counts.fold<int>(0, (a, b) => a + b), 90);
  });

  test('no question appears twice on one paper', () {
    final paper = buildFullMock(
        categories: categories, all: bank, random: Random(3));
    expect(paper.map((q) => q.id).toSet().length, paper.length);
  });

  test('apportionment always adds up to the paper', () {
    for (final total in [10, 65, 90, 100]) {
      final counts = apportion(total, AppConfig.domainWeights);
      expect(counts.fold<int>(0, (a, b) => a + b), total);
      expect(counts.every((c) => c >= 0), isTrue);
    }
  });

  test('a short domain is filled from the rest instead of shipping short', () {
    // Only the first domain has questions: a full mock must still be 90 long.
    final onlyFirst = bank.where((q) => q.categoryId == categories.first.id).toList();
    final paper = buildFullMock(
        categories: categories, all: onlyFirst, random: Random(5));
    expect(paper.length, min(90, onlyFirst.length));
  });
}
