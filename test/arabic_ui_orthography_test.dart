// One orthography in the Arabic UI. A sentence ends with a full stop, and the
// Arabic decimal separator only ever sits between two digits. Both of these
// came from the same machine-translation habit, so both are guarded here.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final src = File('lib/core/l10n/strings.dart').readAsStringSync();

  test('no string ends on an Arabic comma', () {
    // "،" then optional quote characters then the end of the line.
    final bad = RegExp('\u060C[\'"]{1,3},?[ \\t]*\$', multiLine: true)
        .allMatches(src)
        .length;
    expect(bad, 0, reason: 'a sentence ends with a full stop, not a comma');
  });

  test('the decimal separator only sits between digits', () {
    expect(src, isNotEmpty,
        reason: 'the strings source is the subject of this test; an empty read would pass it');
    final bad = <String>[];
    for (var i = 0; i < src.length; i++) {
      if (src[i] != '\u066B') continue;
      final before = i > 0 ? src[i - 1] : '';
      final after = i + 1 < src.length ? src[i + 1] : '';
      if (!RegExp(r'\d').hasMatch(before) || !RegExp(r'\d').hasMatch(after)) {
        final start = i > 20 ? i - 20 : 0;
        bad.add(src.substring(start, i + 1).replaceAll('\n', ' '));
      }
    }
    expect(bad, isEmpty, reason: 'stray decimal separator: ${bad.take(3)}');
  });
}
