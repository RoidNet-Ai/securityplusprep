// A row that looks like a control and does nothing when tapped reads as a
// broken app. This scan fails when a ListTile in the UI has no onTap and is not
// explicitly disabled or owned by an ExpansionTile (which expands on tap).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every tappable-looking ListTile has a tap handler', () {
    final offenders = <String>[];
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));

    for (final f in files) {
      final src = f.readAsStringSync();
      final lines = src.split('\n');
      for (var i = 0; i < lines.length; i++) {
        if (!lines[i].contains('ListTile(')) continue;
        final block = lines.skip(i).take(30).join('\n');
        if (block.contains('onTap:')) continue;
        if (block.contains('enabled: false')) continue;
        final from = i > 60 ? i - 60 : 0;
        final above = lines.skip(from).take(i - from).join('\n');
        if (above.contains('ExpansionTile(')) continue;
        offenders.add('${f.path}:${i + 1}');
      }
    }
    expect(offenders, isEmpty,
        reason: 'ListTile with no onTap (wire it or disable it): ${offenders.join(', ')}');
  });
}
