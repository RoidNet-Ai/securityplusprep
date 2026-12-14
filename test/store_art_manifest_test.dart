// The store art types the question count into a PNG that no test can read, so
// two things could drift without anyone noticing: the number painted into the
// image, and the image itself (regenerated for one locale, forgotten for
// another). This reads the checked-in manifest, which records both for every
// shipping path, and holds it to the bank.
//
// The count in the art is a floor, never the live size: a number baked into an
// image can only change by regenerating and re-uploading it, so the listing
// would otherwise show a stale count between releases. The text fields carry
// the exact number.
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';

/// How many questions the bank ships, summed from the category files.
int bankCount([String dir = 'assets/questions']) {
  var total = 0;
  for (final file in Directory(dir).listSync()) {
    if (file is! File || !file.path.endsWith('.json')) continue;
    if (file.path.endsWith('manifest.json')) continue;
    final data = jsonDecode(file.readAsStringSync());
    final list = data is List ? data : (data as Map)['questions'] as List;
    total += list.length;
  }
  return total;
}

/// The floor the art is allowed to state: the bank rounded down to a hundred.
int floorOf(int bank) => (bank ~/ 100) * 100;

String hashOf(List<int> bytes) => sha256.convert(bytes).toString();

/// Width and height out of the PNG IHDR chunk, without an image library.
(int, int) pngSize(List<int> b) {
  const signature = [137, 80, 78, 71, 13, 10, 26, 10];
  for (var i = 0; i < signature.length; i++) {
    expect(b[i], signature[i], reason: 'not a PNG: bad signature byte $i');
  }
  expect(String.fromCharCodes(b.sublist(12, 16)), 'IHDR',
      reason: 'the first chunk of a PNG is IHDR');
  int read32(int at) =>
      (b[at] << 24) | (b[at + 1] << 16) | (b[at + 2] << 8) | b[at + 3];
  return (read32(16), read32(20));
}

void main() {
  final manifestFile = File('store/art_manifest.json');
  final manifest =
      manifestFile.existsSync() ? jsonDecode(manifestFile.readAsStringSync()) as Map : null;

  test('the art manifest exists and names the generator that writes the art', () {
    expect(manifest, isNotNull,
        reason: 'store/art_manifest.json is missing, so nothing ties the shipped '
            'PNG to the count painted into it');
    expect(manifest!['generator'], 'store/make_store_graphics.py',
        reason: 'the manifest has to name the script, so a reader can regenerate '
            'the art rather than reverse-engineer it');
    expect(File(manifest['generator'] as String).existsSync(), isTrue,
        reason: 'the generator the manifest names does not exist');
  });

  test('the count painted into the art is the floor, not the live count', () {
    final bank = bankCount();
    final floor = floorOf(bank);
    expect(floor, greaterThan(0),
        reason: 'the bank is $bank, under a hundred, so a floored number would be '
            'zero; the art would have to state the count plainly again');
    final recorded = manifest!['bank'] as Map;
    expect(recorded['count'], bank,
        reason: 'the manifest records ${recorded['count']} questions and the bank '
            'ships $bank; regenerate the art and update the manifest together');
    expect(recorded['painted'], floor,
        reason: 'the manifest says the art paints ${recorded['painted']} and the '
            'floor for $bank is $floor');
    for (final entry in (manifest['art'] as List)) {
      expect(entry['paintedCount'], floor,
          reason: '${entry['path']} states ${entry['paintedCount']} and the floor '
              'for the $bank-question bank is $floor');
    }
  });

  test('every shipping path holds the file the manifest hashed', () {
    final art = manifest!['art'] as List;
    expect(art, isNotEmpty, reason: 'the manifest lists no shipping paths');
    for (final entry in art) {
      final path = entry['path'] as String;
      final file = File(path);
      expect(file.existsSync(), isTrue,
          reason: '$path is listed in the manifest and missing from the repo, so '
              'Play would be uploaded without a feature graphic for that locale');
      final bytes = file.readAsBytesSync();
      expect(hashOf(bytes), entry['sha256'],
          reason: '$path does not match the hash in the manifest: the image in the '
              'repo is not the one the manifest describes, so regenerate the art '
              'and update the hash in the same commit');
      final (w, h) = pngSize(bytes);
      expect([w, h], [entry['width'], entry['height']],
          reason: '$path is ${w}x$h and the manifest says '
              '${entry['width']}x${entry['height']}');
      expect([w, h], [1024, 500],
          reason: 'Play requires a 1024x500 feature graphic, not ${w}x$h');
    }
  });

  test('a file that changed under the manifest is caught', () {
    // Proven on bytes rather than on the real file, so the comparison has teeth.
    final bytes = File((manifest!['art'] as List).first['path'] as String)
        .readAsBytesSync();
    final tampered = List<int>.from(bytes)..[100] = bytes[100] ^ 0xFF;
    expect(hashOf(tampered), isNot(manifest['art'][0]['sha256']),
        reason: 'flipping a byte did not change the hash, so the hash comparison '
            'proves nothing');
  });
}
