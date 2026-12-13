// The store listing says the study content works offline. That is a claim about
// the code, and until now nothing tied the sentence to it: a single import of an
// HTTP client in the study path would make the listing false and every test would
// stay green, because nothing reads the claim.
//
// So the claim is checked the way the count claims are: read the thing that makes
// it true and fail when it stops being true. The bank ships inside the app, and no
// study screen reaches the network.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Directories that make up the study path: the screens a reader uses to study
/// and the state and models behind them.
const _studyPath = ['lib/features', 'lib/core/state', 'lib/core/models'];

/// Anything that can open a connection from Dart.
const _networkApis = [
  "package:http/",
  "package:dio/",
  "package:web_socket_channel/",
  "HttpClient",
  "Socket.connect",
  "WebSocket.connect",
  "InternetAddress.lookup",
];

List<File> _dartFiles(String dir) => Directory(dir)
    .listSync(recursive: true)
    .whereType<File>()
    .where((f) => f.path.endsWith('.dart'))
    .toList();

void main() {
  test('no study screen can reach the network', () {
    final offenders = <String>[];
    for (final dir in _studyPath) {
      for (final f in _dartFiles(dir)) {
        final src = f.readAsStringSync();
        for (final api in _networkApis) {
          if (src.contains(api)) offenders.add('${f.path}: $api');
        }
      }
    }
    expect(offenders, isEmpty,
        reason: 'the listing says the study content works offline, so nothing in '
            'the study path may open a connection: $offenders');
  });

  test('no network client is a dependency of the app', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    for (final dep in ['http:', 'dio:', 'web_socket_channel:']) {
      expect(RegExp('^\\s+$dep', multiLine: true).hasMatch(pubspec), isFalse,
          reason: '$dep is declared in pubspec.yaml, which puts a network '
              'client one import away from the study path');
    }
  });

  test('the question bank ships inside the app', () {
    final bank = Directory('assets/questions')
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.json') && !f.path.endsWith('manifest.json'))
        .toList();
    expect(bank, isNotEmpty, reason: 'no question files in assets/questions');
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('assets/questions/'),
        reason: 'the bank is not declared as an asset, so a build would ship '
            'without it and the offline claim would be false');
  });
}
