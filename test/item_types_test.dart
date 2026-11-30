import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:securityplusprep/core/models/question.dart';

Question seq() => const Question(
      id: 'sq-t',
      categoryId: 'pbq',
      question: 'Order the steps',
      choices: ['One', 'Two', 'Three'],
      answerIndex: 0,
      explanation: 'x',
      source: 'test',
      type: 'sequence',
    );

Question mat() => const Question(
      id: 'mq-t',
      categoryId: 'pbq',
      question: 'Match',
      choices: [],
      answerIndex: 0,
      explanation: 'x',
      source: 'test',
      type: 'match',
      pairs: [
        ['A', 'a'],
        ['B', 'b'],
        ['C', 'c'],
      ],
    );

void main() {
  test('sequence is correct only in authored order', () {
    final q = seq();
    expect(q.isCorrect([0, 1, 2]), isTrue);
    expect(q.isCorrect([1, 0, 2]), isFalse);
    expect(q.isCorrect([0, 1]), isFalse);
    expect(q.correctAnswerText, 'One -> Two -> Three');
  });

  test('match is correct only when every pair is authored', () {
    final q = mat();
    expect(q.isCorrect([0, 1, 2]), isTrue);
    expect(q.isCorrect([2, 1, 0]), isFalse);
    expect(q.isCorrect([0, 1]), isFalse);
    expect(q.correctAnswerText, 'A: a; B: b; C: c');
  });

  test('shuffled keeps sequence and match order untouched', () {
    final s = seq().shuffled(Random(42));
    expect(s.choices, ['One', 'Two', 'Three']);
    final m = mat().shuffled(Random(42));
    expect(m.pairs.first, ['A', 'a']);
  });

  test('fromJson parses type and pairs, defaulting to mcq', () {
    final q = Question.fromJson('pbq', {
      'id': 'x1',
      'q': 'Match',
      'pairs': [
        ['L', 'R'],
        ['L2', 'R2'],
        ['L3', 'R3'],
      ],
      'type': 'match',
      'explanation': 'e',
      'source': 's',
    });
    expect(q.type, 'match');
    expect(q.pairs.length, 3);
    final plain = Question.fromJson('pbq', {
      'id': 'x2',
      'q': 'Q',
      'choices': ['a', 'b', 'c', 'd'],
      'answer': 2,
      'explanation': 'e',
      'source': 's',
    });
    expect(plain.type, 'mcq');
    expect(plain.isCorrect([2]), isTrue);
  });
}
