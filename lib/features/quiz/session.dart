import '../../core/models/question.dart';

enum QuizMode { practice, exam }

/// Everything a quiz run needs, passed as router extra.
class QuizConfig {
  const QuizConfig({
    required this.title,
    required this.questions,
    required this.mode,
    this.categoryId = '',
    this.timeLimitSec,
    this.proOnly = false,
    this.shuffleSeed,
  });

  final String title;
  final List<Question> questions;
  final QuizMode mode;
  final String categoryId;

  /// Null for untimed practice.
  final int? timeLimitSec;

  /// Weak-area drills: free users see the paywall instead.
  final bool proOnly;

  /// Fixed seed for sequence/match display shuffles (tests, demos).
  final int? shuffleSeed;
}

class QuizOutcome {
  const QuizOutcome({
    required this.config,
    required this.answers,
    required this.secondsUsed,
  });

  final QuizConfig config;

  /// question index -> selection: [choiceIndex] for mcq, the displayed
  /// order of original indices for sequence, and per-left-row chosen right
  /// indices for match.
  final Map<int, List<int>> answers;
  final int secondsUsed;

  int get correctCount {
    var n = 0;
    answers.forEach((i, sel) {
      if (config.questions[i].isCorrect(sel)) n++;
    });
    return n;
  }

  List<int> get missedIndexes {
    final out = <int>[];
    answers.forEach((i, sel) {
      if (!config.questions[i].isCorrect(sel)) out.add(i);
    });
    return out;
  }
}
