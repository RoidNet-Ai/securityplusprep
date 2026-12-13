// The Arabic read audit is a list, not a count. This makes it a gate: any item
// in the bank that is not in tool/arabic_audit_baseline.txt must have its own
// entry in tool/arabic_read_log.txt, so a new batch cannot land unaudited.
//
// The baseline exists because the log records the pre-rename id scheme
// (d1q-0001 ...) and the bank now uses sp-0001 ...; the two files cannot be
// joined by id. Adding an id to the baseline is therefore a deliberate act that
// shows up in a diff, which is the point.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every bank item added since the audit has a read entry', () {
    final baseline = File('tool/arabic_audit_baseline.txt')
        .readAsLinesSync()
        .where((l) => l.isNotEmpty && !l.startsWith('#'))
        .toSet();
    expect(baseline.length, greaterThan(1000),
        reason: 'the baseline file did not load, so this gate would pass over '
            'nothing');

    final log = <String>{};
    // The log holds two id schemes: the pre-rename one (sq-146, sp-001) and the
    // current per-domain one (d1q-0342, which carries a digit inside the prefix).
    // The old pattern only matched the first, so a current-scheme id written into
    // the log was invisible to this gate and the item stayed unaudited while the
    // log looked like it covered it.
    final idLine = RegExp(r'^[a-z][a-z0-9]*-\d{3,4}$');
    for (final line in File('tool/arabic_read_log.txt').readAsLinesSync()) {
      final t = line.trim();
      if (idLine.hasMatch(t)) log.add(t);
    }
    expect(log, isNotEmpty, reason: 'the read log has no ids in it');

    final bank = <String>{};
    for (var d = 1; d <= 5; d++) {
      final doc = jsonDecode(File('assets/questions/d$d.json').readAsStringSync())
          as Map<String, dynamic>;
      for (final q in doc['questions'] as List<dynamic>) {
        bank.add((q as Map<String, dynamic>)['id'] as String);
      }
    }
    expect(bank.length, greaterThan(1000), reason: 'the bank did not load');

    final unaudited = [
      for (final id in bank)
        if (!baseline.contains(id) && !log.contains(id)) id
    ]..sort();
    expect(unaudited, isEmpty,
        reason: 'these items are in the bank, are not in the audit baseline and '
            'have no read entry: ${unaudited.take(20).toList()}'
            '${unaudited.length > 20 ? ' and ${unaudited.length - 20} more' : ''}');
  });
}
