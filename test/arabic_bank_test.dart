// Guards the Arabic explanation bank against machine-made leftovers: an
// untranslated English phrase, a placeholder that never got written, a
// sentence that stops mid-thought, or a word repeated across a clause seam.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final bank = json.decode(
          File('assets/questions/i18n/ar.json').readAsStringSync()) as Map<String, dynamic>;
  final allowed = File('tool/arabic_terms.txt')
      .readAsLinesSync()
      .where((l) => l.trim().isNotEmpty && !l.trimLeft().startsWith('#'))
      .expand((l) => l.trim().split(RegExp(r'\s+')))
      .toSet();

  test('the bank and the term list are not empty', () {
    // Every other test here loops over these two, so an empty one makes them
    // all pass without checking anything.
    expect(bank, isNotEmpty, reason: 'the Arabic bank is empty');
    expect(allowed, isNotEmpty, reason: 'the Latin term list is empty');
  });

  final arabic = RegExp(r'[\u0600-\u06FF]');
  final latinWord = RegExp(r'[A-Za-z][A-Za-z0-9\-\.\+/]*');
  final placeholder = RegExp(r'TODO|TBD|XXX|\?\?|\{[^}]*\}|<[^>]*>|lorem',
      caseSensitive: false);
  final endsSentence = RegExp(r'[.!?\u061F]$');

  test('every Arabic explanation is Arabic, not a placeholder', () {
    expect(bank, isNotEmpty, reason: 'the Arabic bank is the subject of this test; without it the loop below examines nothing');
    final bad = <String>[];
    for (final e in bank.entries) {
      final t = (e.value as String).trim();
      if (!arabic.hasMatch(t)) bad.add('${e.key}: no Arabic letters');
      if (placeholder.hasMatch(t)) bad.add('${e.key}: placeholder marker');
    }
    expect(bad, isEmpty, reason: bad.take(10).join(' | '));
  });

  test('no untranslated English left in the Arabic bank', () {
    expect(bank, isNotEmpty, reason: 'the Arabic bank is the subject of this test; without it the loop below examines nothing');
    final bad = <String>[];
    for (final e in bank.entries) {
      for (final m in latinWord.allMatches(e.value as String)) {
        final w = m.group(0)!.replaceAll(RegExp(r'[.,:;!?]+$'), '');
        if (w.isNotEmpty && !allowed.contains(w)) {
          bad.add('${e.key}: "$w"');
          break;
        }
      }
    }
    expect(bad, isEmpty, reason: bad.take(10).join(' | '));
  });

  test('every explanation ends like a sentence', () {
    expect(bank, isNotEmpty, reason: 'the Arabic bank is the subject of this test; without it the loop below examines nothing');
    final bad = <String>[];
    for (final e in bank.entries) {
      if (!endsSentence.hasMatch((e.value as String).trim())) {
        bad.add(e.key);
      }
    }
    expect(bad, isEmpty, reason: bad.take(10).join(', '));
  });

  test('no doubled spaces and no word repeated across a clause seam', () {
    expect(bank, isNotEmpty, reason: 'the Arabic bank is the subject of this test; without it the loop below examines nothing');
    final bad = <String>[];
    for (final e in bank.entries) {
      final t = e.value as String;
      if (RegExp(r'  ').hasMatch(t) || RegExp(r'\s[.,\u060C]').hasMatch(t)) {
        bad.add('${e.key}: spacing');
        continue;
      }
      if (RegExp(r'\b(\S+)\s+\1\b').hasMatch(t)) {
        bad.add('${e.key}: repeated word');
      }
    }
    expect(bad, isEmpty, reason: bad.take(10).join(' | '));
  });
}
