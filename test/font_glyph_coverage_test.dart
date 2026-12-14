// A bundled face that lacks a glyph the app emits draws the reader a box, and
// no other test here can see it: the string is right, the layout is right, and
// the character simply is not in the font.
//
// This reads the cmap of every shipped face and fails on any character the app
// can put on screen that neither face carries. Two things are deliberately out
// of scope, each for a reason:
//   - the Material icon range (U+E000..U+F8FF), drawn by MaterialIcons, not by
//     the text faces;
//   - anything above U+FFFF, which the shipped faces do not attempt and which
//     the app does not put in body text.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

/// Code points covered by one TrueType font file, read from its cmap table.
Set<int> coveredCodePoints(String path) {
  final b = ByteData.sublistView(File(path).readAsBytesSync());
  int u16(int o) => b.getUint16(o);
  int u32(int o) => b.getUint32(o);

  final numTables = u16(4);
  var cmap = -1;
  for (var i = 0; i < numTables; i++) {
    final rec = 12 + i * 16;
    final tag = String.fromCharCodes(
        [for (var k = 0; k < 4; k++) b.getUint8(rec + k)]);
    if (tag == 'cmap') {
      cmap = u32(rec + 8);
      break;
    }
  }
  expect(cmap, greaterThan(0), reason: '$path has no cmap table');

  final out = <int>{};
  final subtables = u16(cmap + 2);
  for (var i = 0; i < subtables; i++) {
    final rec = cmap + 4 + i * 8;
    final off = cmap + u32(rec + 4);
    final format = u16(off);
    if (format == 4) {
      final segX2 = u16(off + 6);
      final seg = segX2 ~/ 2;
      final endBase = off + 14;
      final startBase = endBase + segX2 + 2;
      final deltaBase = startBase + segX2;
      final rangeBase = deltaBase + segX2;
      for (var s = 0; s < seg; s++) {
        final end = u16(endBase + s * 2);
        final start = u16(startBase + s * 2);
        final delta = u16(deltaBase + s * 2);
        final ro = u16(rangeBase + s * 2);
        if (start == 0xFFFF) continue;
        for (var c = start; c <= end; c++) {
          // The covered code point is the character, not the glyph index. An
          // earlier version added the glyph index to the set, which reported
          // three characters as missing that both faces carry.
          if (ro == 0) {
            if (((c + delta) & 0xFFFF) != 0) out.add(c);
          } else {
            final gi = u16(rangeBase + s * 2 + ro + (c - start) * 2);
            if (gi != 0) out.add(c);
          }
        }
      }
    } else if (format == 12) {
      final groups = u32(off + 12);
      for (var g = 0; g < groups; g++) {
        final rec2 = off + 16 + g * 12;
        final start = u32(rec2);
        final end = u32(rec2 + 4);
        if (start == 0xFFFFFFFF) continue;
        for (var c = start; c <= end && c - start < 0x10000; c++) {
          out.add(c);
        }
      }
    }
  }
  return out;
}

/// Every character the app can put on screen: the bank, its Arabic
/// explanations, the glossary and the string table the UI reads.
Set<int> shippedCharacters() {
  final out = <int>{};
  void take(String text) {
    for (final r in text.runes) {
      if (r >= 0x20 && r <= 0xFFFF) out.add(r);
    }
  }

  final jsonFiles = <File>[
    ...Directory('assets/questions')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.json')),
    File('assets/glossary.json'),
  ];
  for (final f in jsonFiles) {
    final decoded = jsonDecode(f.readAsStringSync());
    void walk(Object? o) {
      if (o is String) {
        take(o);
      } else if (o is List) {
        o.forEach(walk);
      } else if (o is Map) {
        o.values.forEach(walk);
      }
    }

    walk(decoded);
  }
  for (final f in Directory('lib/core/l10n')
      .listSync()
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))) {
    take(f.readAsStringSync());
  }
  return out;
}

void main() {
  test('every character the app emits is in a shipped face', () {
    final faces = [
      'assets/fonts/Almarai-Regular.ttf',
      'assets/fonts/Almarai-Bold.ttf',
      'assets/fonts/NotoSans-Regular.ttf',
    ];
    final covered = <int>{};
    for (final f in faces) {
      expect(File(f).existsSync(), isTrue, reason: f);
      covered.addAll(coveredCodePoints(f));
    }
    expect(covered.length, greaterThan(500),
        reason: 'the cmap parse returned almost nothing, so this gate would '
            'pass over every character');

    final shipped = shippedCharacters();
    expect(shipped.length, greaterThan(100),
        reason: 'no shipped text was collected, so nothing was checked');

    final missing = <String>[];
    for (final cp in shipped) {
      if (cp >= 0xE000 && cp <= 0xF8FF) continue; // MaterialIcons, not text.
      if (!covered.contains(cp)) {
        missing.add('U+${cp.toRadixString(16).toUpperCase().padLeft(4, '0')} '
            '"${String.fromCharCode(cp)}"');
      }
    }
    expect(missing, isEmpty,
        reason: 'these characters are emitted by the app but no shipped face '
            'carries them, so a reader sees a box: $missing');
  });
}
