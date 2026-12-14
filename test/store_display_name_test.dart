// The store display name is fastlane/metadata/android/en-US/title.txt. Any
// other file in the repo that claims to be the app's name is a second copy,
// and a second copy is what goes stale: awscloudpractitioner's store/fastlane
// drafts still said "AWS Cloud Practitioner 2027" long after the live title
// dropped the year, so anyone who found the draft first read a wrong name.
//
// Localized titles legitimately differ from the en-US one, so this does not
// compare them. It catches the failure that actually happened: a year baked
// into a name, which is how a stale title reads as current.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('no title or name file carries a year', () {
    final live = File('fastlane/metadata/android/en-US/title.txt');
    expect(live.existsSync(), isTrue,
        reason: 'the live store title is missing, so this gate would pass over '
            'nothing');
    final liveName = live.readAsStringSync().trim();
    expect(liveName, isNotEmpty, reason: 'the live store title is empty');
    expect(RegExp(r'\b20\d\d\b').hasMatch(liveName), isFalse,
        reason: 'the live store title carries a year: "$liveName"');

    final offenders = <String>[];
    for (final entity in Directory('.')
        .listSync(recursive: true, followLinks: false)) {
      if (entity is! File) continue;
      final path = entity.path;
      if (path.contains('/build/') ||
          path.contains('/.git/') ||
          path.contains('/.dart_tool/')) {
        continue;
      }
      final name = path.split('/').last;
      if (name != 'title.txt' && name != 'name.txt') continue;
      final text = entity.readAsStringSync().trim();
      final year = RegExp(r'\b20\d\d\b').firstMatch(text);
      if (year != null) offenders.add('$path: "$text"');
    }
    expect(offenders, isEmpty,
        reason: 'these files name the app with a year in it, which reads as a '
            'current title and is not one: $offenders');
  });
}
