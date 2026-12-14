// Print the near-duplicate pairs the gate would fail on, with both stems and both
// correct answers, so the list can be read rather than counted.
//
//   dart run tool/dup_scan.dart [containmentFloor] [ratioFloor] [answerFloor]
//
// The gate in test/near_duplicate_gate_test.dart runs the same measure; this tool
// exists because a threshold cannot see what a reader can. Read the pairs before
// you merge anything.
// ignore_for_file: avoid_print
import 'dup_measure.dart';

void main(List<String> args) {
  final containmentFloor = args.isNotEmpty ? double.parse(args[0]) : 0.9;
  final ratioFloor = args.length > 1 ? double.parse(args[1]) : 0.65;
  final answerFloor = args.length > 2 ? double.parse(args[2]) : 0.8;

  final rows = readBank();
  final full = readBankFull();
  final pairs = nearDuplicates(rows,
      containmentFloor: containmentFloor,
      ratioFloor: ratioFloor,
      answerFloor: answerFloor);

  print('${rows.length} questions, ${pairs.length} pairs flagged '
      '(containment >= $containmentFloor and ratio >= $ratioFloor and '
      'answer >= $answerFloor)');
  for (final p in pairs) {
    final a = full[p.a]!;
    final b = full[p.b]!;
    print('--- $p');
    print('  A ${p.a}: ${a['q']}');
    print('    correct: ${(a['choices'] as List)[a['answer'] as int]}');
    print('  B ${p.b}: ${b['q']}');
    print('    correct: ${(b['choices'] as List)[b['answer'] as int]}');
  }
}
