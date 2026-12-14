// Every character the app ships has to be drawn by a face the app carries.
//
// The app names Almarai for Arabic and Noto Sans for the Latin locales
// (lib/core/theme/app_theme.dart), both shipped in assets/fonts, so nothing
// should reach a device font. What was missing was the proof: a character in
// neither face is drawn by the platform's fallback font, or as a hollow box on
// a device that has none, and no string test can see it because the string is
// right. So this reads the cmap of every shipped face and fails on any
// character the app can put on screen that no face carries.
//
// Four parts, and all four matter:
//   1. the locale tables, every language the app ships, read through
//      Strings.debugTable so it is the table the screens actually look up;
//   2. every string literal under lib/, because a string typed into a widget
//      never enters a table and is exactly how the missing hyphen was found in
//      the app that started this guard;
//   3. controls in both directions, so a parse that read nothing cannot look
//      like a pass;
//   4. count floors, so a scan that returned nothing fails instead of passing
//      vacuously.
//
// The parse trap, learned on the photo lane's first version: a format-4
// segment's start..end range is not coverage. A code inside a range can still
// map to glyph 0, which is the empty box this exists to catch, so the glyph
// index is resolved through idRangeOffset and idDelta and a code only counts
// when that index is not 0.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:securityplusprep/core/l10n/strings.dart';
import 'package:flutter_test/flutter_test.dart';

const _faces = [
  'assets/fonts/Almarai-Regular.ttf',
  'assets/fonts/Almarai-Bold.ttf',
  'assets/fonts/NotoSans-Regular.ttf',
];

/// Code points covered by one TrueType font file, read from its cmap table.
class _Font {
  _Font(this.path) {
    _read(File(path).readAsBytesSync());
  }

  final String path;
  final Set<int> codePoints = <int>{};

  int _u16(ByteData d, int o) => d.getUint16(o, Endian.big);
  int _u32(ByteData d, int o) => d.getUint32(o, Endian.big);

  void _read(Uint8List bytes) {
    final d = ByteData.sublistView(bytes);
    final tables = <String, int>{};
    final count = _u16(d, 4);
    for (var i = 0; i < count; i++) {
      final rec = 12 + i * 16;
      final tag = String.fromCharCodes(bytes.sublist(rec, rec + 4));
      tables[tag] = _u32(d, rec + 8);
    }
    final cmap = tables['cmap'];
    expect(cmap, isNotNull, reason: '$path has no cmap table');
    final subtables = _u16(d, cmap! + 2);
    for (var i = 0; i < subtables; i++) {
      final rec = cmap + 4 + i * 8;
      final sub = cmap + _u32(d, rec + 4);
      switch (_u16(d, sub)) {
        case 4:
          final segX2 = _u16(d, sub + 6);
          final segs = segX2 ~/ 2;
          final endBase = sub + 14;
          final startBase = endBase + segX2 + 2;
          final deltaBase = startBase + segX2;
          final rangeBase = deltaBase + segX2;
          for (var s = 0; s < segs; s++) {
            final start = _u16(d, startBase + s * 2);
            final end = _u16(d, endBase + s * 2);
            if (start == 0xFFFF) continue;
            final delta = d.getInt16(deltaBase + s * 2, Endian.big);
            final rangeOffset = _u16(d, rangeBase + s * 2);
            for (var c = start; c <= end; c++) {
              var glyph = rangeOffset == 0
                  ? (c + delta) & 0xFFFF
                  : _u16(d, rangeBase + s * 2 + rangeOffset + (c - start) * 2);
              if (rangeOffset != 0 && glyph != 0) {
                glyph = (glyph + delta) & 0xFFFF;
              }
              if (glyph != 0) codePoints.add(c);
            }
          }
        case 12:
          final groups = _u32(d, sub + 12);
          for (var g = 0; g < groups; g++) {
            final go = sub + 16 + g * 12;
            final start = _u32(d, go);
            final end = _u32(d, go + 4);
            for (var c = start; c <= end; c++) {
              codePoints.add(c);
            }
          }
      }
    }
    expect(codePoints, isNotEmpty, reason: '$path has an empty cmap');
  }
}

Set<int> _allFaces() {
  final covered = <int>{};
  for (final face in _faces) {
    expect(File(face).existsSync(), isTrue, reason: face);
    covered.addAll(_Font(face).codePoints);
  }
  expect(covered.length, greaterThan(500),
      reason: 'the cmap parse returned almost nothing, so every check below '
          'would pass over every character');
  return covered;
}

/// Code points the app draws that no shipped face carries, and that are known
/// and not yet fixed. Each entry names where it is drawn, so it cannot be a
/// silent exclusion, and the test fails once the character becomes covered,
/// which forces the entry to be deleted rather than left behind.
///
/// Nothing else belongs here. A new character that no face carries is a defect
/// in whatever wrote it, not an entry to add.
const _knownGaps = <int, String>{
  0x2713: 'results page: the correct-answer mark, a literal "✓" in a Text',
  0x2717: 'results page: the wrong-answer mark, a literal "✗" in a Text',
};

void main() {
  test('every character in the locale tables is carried by a shipped face', () {
    final covered = _allFaces();
    var strings = 0;
    var characters = 0;
    final missing = <String>[];
    Strings.debugTable.forEach((code, table) {
      table.forEach((key, value) {
        strings++;
        characters += value.length;
        for (final rune in value.runes) {
          if (rune < 0x20 || rune > 0xFFFF) continue;
          if (rune >= 0xE000 && rune <= 0xF8FF) continue; // MaterialIcons.
          if (!covered.contains(rune)) {
            missing.add('U+${rune.toRadixString(16).toUpperCase().padLeft(4, '0')} '
                '(${String.fromCharCode(rune)}) in strings.dart ($code) "$key"');
          }
        }
      });
    });
    expect(strings, greaterThan(100),
        reason: 'only $strings strings were read, which is too few to be the '
            'shipped table, so a pass here would mean nothing');
    expect(missing.toSet(), isEmpty,
        reason: 'these characters are in a shipped table and in no face the app '
            'carries, so the reader sees a fallback glyph or a box:\n'
            '${missing.toSet().join('\n')}');
    expect(characters, greaterThan(1000),
        reason: 'checked $strings strings and $characters characters');
  });

  test('every character in the question bank and glossary is carried by a shipped face', () {
    final covered = _allFaces();
    final files = <File>[
      ...Directory('assets/questions')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.json')),
      File('assets/glossary.json'),
    ]..sort((a, b) => a.path.compareTo(b.path));
    expect(files, isNotEmpty, reason: 'no bank files found, so nothing was checked');
    var strings = 0;
    var characters = 0;
    final missing = <String>[];
    for (final f in files) {
      void walk(Object? o, String path) {
        if (o is String) {
          strings++;
          characters += o.length;
          for (final rune in o.runes) {
            if (rune < 0x20 || rune > 0xFFFF) continue;
            if (rune >= 0xE000 && rune <= 0xF8FF) continue;
            if (!covered.contains(rune)) {
              missing.add('U+${rune.toRadixString(16).toUpperCase().padLeft(4, '0')} '
                  '(${String.fromCharCode(rune)}) in ${f.path} $path');
            }
          }
        } else if (o is List) {
          for (var i = 0; i < o.length; i++) {
            walk(o[i], '$path[$i]');
          }
        } else if (o is Map) {
          o.forEach((k, v) => walk(v, '$path.$k'));
        }
      }

      walk(jsonDecode(f.readAsStringSync()), r'$');
    }
    expect(strings, greaterThan(2000),
        reason: 'only $strings strings were read from the bank, which is too few');
    expect(missing.toSet(), isEmpty,
        reason: 'these characters are in the bank and in no face the app '
            'carries:\n${missing.toSet().join('\n')}');
    expect(characters, greaterThan(100000),
        reason: 'checked $strings strings and $characters characters');
  });

  test('the check can fail: a face does not cover what it does not carry', () {
    // Without these, a parser that read nothing and reported nothing would look
    // exactly like a pass.
    final noto = _Font('assets/fonts/NotoSans-Regular.ttf').codePoints;
    final almarai = _Font('assets/fonts/Almarai-Regular.ttf').codePoints;
    final bold = _Font('assets/fonts/Almarai-Bold.ttf').codePoints;
    // Negative direction: a face that must lack a script, and a face that must
    // lack a symbol. Noto Sans has no Arabic, so an Arabic string that fell back
    // to that face alone would be a wall of boxes.
    expect(noto.contains(0x627), isFalse,
        reason: 'Noto Sans has no Arabic; if this ever holds, the parser is not '
            'reading the cmap and the checks above prove nothing');
    expect(almarai.contains(0x1F600), isFalse, reason: 'no emoji in Almarai');
    expect(bold.contains(0x2713), isFalse,
        reason: 'Almarai Bold does not carry the tick the results page writes');
    // Positive direction: the separators the formatter actually writes, and two
    // scripts that must be there. A parser that read nothing satisfies every
    // isFalse above, so these are what prove it read the tables.
    expect(almarai.contains(0x066B), isTrue,
        reason: 'Almarai carries the Arabic decimal separator the app writes');
    expect(almarai.contains(0x066C), isTrue,
        reason: 'Almarai carries the Arabic thousands separator');
    expect(almarai.contains(0x627), isTrue,
        reason: 'Almarai draws Arabic; an empty read would fail here');
    expect(noto.contains(0x41), isTrue,
        reason: 'Noto Sans draws Latin; an empty read would fail here');
  });

  test('every character the code writes into the UI has a glyph', () {
    final covered = _allFaces();
    final missing = <String>[];
    var literals = 0;
    final patterns = [
      RegExp(r"'([^'\\\n]|\\.)*'"),
      RegExp(r'"([^"\\\n]|\\.)*"'),
    ];
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .toList()
      ..sort((a, b) => a.path.compareTo(b.path));
    expect(files, isNotEmpty, reason: 'no source files found, so nothing was checked');
    for (final file in files) {
      final source = file.readAsStringSync();
      final matches = <RegExpMatch>[
        for (final p in patterns) ...p.allMatches(source),
      ];
      for (final match in matches) {
        final text = match.group(0)!;
        literals++;
        for (final rune in text.runes) {
          if (rune < 0x20 || rune > 0xFFFF) continue;
          if (rune >= 0xE000 && rune <= 0xF8FF) continue;
          if (covered.contains(rune)) continue;
          if (_knownGaps.containsKey(rune)) continue;
          missing.add('${file.path} U+${rune.toRadixString(16).toUpperCase()} '
              '(${String.fromCharCode(rune)}) in $text');
        }
      }
    }
    expect(literals, greaterThan(500),
        reason: 'only $literals literals were read, which is too few to be the '
            "app's own source, so a pass here would mean nothing");
    expect(missing.toSet(), isEmpty,
        reason: 'these characters are typed into the app and carried by no face '
            'it ships:\n${missing.toSet().join('\n')}');
    // The known gaps are recorded, not forgotten: an entry that stops being
    // missing means the character was fixed and the entry must be deleted.
    final stillMissing = <int>[
      for (final cp in _knownGaps.keys)
        if (!covered.contains(cp)) cp,
    ];
    expect(stillMissing, _knownGaps.keys.toList(),
        reason: 'a recorded gap is no longer missing, so delete its entry from '
            '_knownGaps: ${_knownGaps.keys.toSet().difference(stillMissing.toSet())}');
  });
}
