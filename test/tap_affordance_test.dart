// A row that looks like a control and does nothing when tapped reads as a
// broken app. This scan fails when a ListTile in the UI has no onTap and is not
// disabled, not hosting its own control, and not marked as a plain record.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _hostsControl = 'SegmentedButton|DropdownButton|Switch|Slider|Checkbox';

void main() {
  test('every tappable-looking ListTile has a tap handler', () {
    final offenders = <String>[];
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));
    expect(files, isNotEmpty,
        reason: 'lib/ is the subject of this test; an empty listing would pass every check below');

    for (final f in files) {
      final lines = f.readAsStringSync().split('\n');
      for (var i = 0; i < lines.length; i++) {
        if (!lines[i].contains('ListTile(')) {
          continue;
        }
        final start = i >= 3 ? i - 3 : 0;
        final window = lines.skip(start).take(i - start + 30).join('\n');
        final wired = window.contains('onTap:') ||
            window.contains('enabled: false') ||
            // The row hosts its own control, so the row is not the target.
            RegExp(_hostsControl).hasMatch(window) ||
            // A plain record row, marked where it is written.
            window.contains('no-tap-ok') ||
            window.contains('ExpansionTile(');
        if (!wired) {
          offenders.add('${f.path}:${i + 1}');
        }
      }
    }
    expect(
        offenders,
        isEmpty,
        reason: 'ListTile with no onTap (wire it, disable it, or mark it '
            'no-tap-ok): ${offenders.join(', ')}');
  });
}
