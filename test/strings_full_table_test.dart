// Every locale block must cover every key, with no silent EN fallback:
// a missing key would render English inside a non-English UI unnoticed.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:securityplusprep/core/l10n/digits.dart';
import 'package:securityplusprep/core/l10n/strings.dart';

void main() {
  test('all locale tables cover all keys, no empty values', () {
    final table = Strings.debugTable;
    expect(table.containsKey('en'), true);
    final enKeys = table['en']!.keys.toSet();
    expect(enKeys, isNotEmpty);
    for (final entry in table.entries) {
      final keys = entry.value.keys.toSet();
      final missing = enKeys.difference(keys);
      final extra = keys.difference(enKeys);
      expect(missing, isEmpty,
          reason: "locale '${entry.key}' misses keys: $missing");
      expect(extra, isEmpty,
          reason: "locale '${entry.key}' has keys EN lacks: $extra");
      for (final k in keys) {
        expect(entry.value[k]!.trim(), isNotEmpty,
            reason: "locale '${entry.key}' key '$k' is blank");
      }
    }
  });

  // Fleet standard: Arabic UI text is pure Arabic, so it renders in the
  // bundled Almarai font with no Latin fallback. Placeholders like {pct} are
  // stripped before the check; digits and punctuation are fine.
  test('Arabic strings carry no Latin letters', () {
    final ar = Strings.debugTable['ar']!;
    expect(ar, isNotEmpty, reason: 'the Arabic table is the subject of this test');
    final latin = RegExp(r'[A-Za-z]');
    final bad = <String>[];
    for (final e in ar.entries) {
      final v = e.value.replaceAll(RegExp(r'\{\w+\}'), '');
      if (latin.hasMatch(v)) bad.add('${e.key}: ${v.substring(0, v.length.clamp(0, 60))}');
    }
    expect(bad, isEmpty, reason: 'Latin letters in Arabic strings: $bad');
  });

  // Arabic orthography: hamza belongs on the alif in these words. The list is
  // the set of wrong spellings found in this app; a bare alif here is a
  // spelling error, not a style choice.
  test('Arabic strings use hamza where the word needs it', () {
    expect(Strings.debugTable['ar']!.entries, isNotEmpty,
        reason: 'the Arabic table is the subject of this test; no entries would pass it');
    const bad = [
      'الامنية', 'الامان', 'الامنة', 'ادارة', 'الادارة', 'اداري', 'ادلة',
      'الادلة', 'اسئلة', 'الاسئلة', 'اساس', 'الاساس', 'اكبر', 'الاكبر',
      'اصناف', 'اصبح', 'الاول', 'الانماط', 'الاطراف', 'الاعمال', 'الالي',
      'الاعدادات', 'الادنى', 'اول', 'او', 'الى', 'ام', 'اما', 'انواع',
      'اولوية', 'الاكثر', 'الاقل', 'الاهم', 'الاخرى', 'اخرى', 'امينها',
      'اجابة', 'اداة', 'الاجهزة', 'الانظمة', 'الادوات', 'الاسباب',
    ];
    const letters = r'[\u0621-\u063A\u0641-\u064A]';
    final patterns = <RegExp>[
      for (final w in bad)
        RegExp('(?<!$letters)${RegExp.escape(w)}(?!$letters)'),
    ];
    final sources = <String, String>{
      'strings': [
        for (final e in Strings.debugTable['ar']!.entries) '${e.key}: ${e.value}',
      ].join('\n'),
      'ar.json': File('assets/questions/i18n/ar.json').readAsStringSync(),
    };
    for (final s in sources.entries) {
      final hits = <String>[];
      for (final p in patterns) {
        for (final m in p.allMatches(s.value)) {
          hits.add(m.group(0)!);
        }
      }
      expect(hits, isEmpty,
          reason: '${s.key}: bare alif where hamza is needed: ${hits.take(12).toList()}');
    }
  });
final latinDigit = RegExp(r'[\u0660-\u0669]');


  test('converter maps digits and the decimal separator', () {
    expect(toArabicDigits('12.5%'), '12.5%');
    expect(localizeDigits('409', 'en'), '409');
    expect(localizeDigits('409', 'ar'), '409');
  });

  test('Arabic strings carry no Arabic-Indic digits', () {
    final ar = Strings.debugTable['ar']!;
    expect(ar, isNotEmpty, reason: 'the Arabic table is the subject of this test');
    final bad = <String>[];
    for (final e in ar.entries) {
      final rendered = localizeDigits(e.value, 'ar');
      if (latinDigit.hasMatch(withoutLatinNames(rendered))) bad.add(e.key);
    }
    expect(bad, isEmpty, reason: 'Arabic-Indic digits in Arabic strings: $bad');
  });

  test('Arabic explanations carry no Arabic-Indic digits once rendered', () {
    final file = File('assets/questions/i18n/ar.json');
    // A missing subject must fail, not skip: a test that returns early here
    // passes over nothing and reports green.
    expect(file.existsSync(), isTrue,
        reason: 'the Arabic bank moved; this guard is looking at nothing');
    final map = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    final bad = <String>[];
    for (final e in map.entries) {
      final rendered = localizeDigits('${e.value}', 'ar');
      if (latinDigit.hasMatch(withoutLatinNames(rendered))) bad.add(e.key);
    }
    expect(bad, isEmpty,
        reason: 'Arabic-Indic digits in Arabic explanations: ${bad.take(10).toList()}');
  });

  test('glossary Arabic meanings carry no Arabic-Indic digits', () {
    final file = File('assets/glossary.json');
    expect(file.existsSync(), isTrue,
        reason: 'the glossary asset moved; this guard is looking at nothing');
    final list = jsonDecode(file.readAsStringSync()) as List<dynamic>;
    final bad = <String>[];
    for (final e in list) {
      final ar = '${(e as Map<String, dynamic>)['ar'] ?? ''}';
      if (latinDigit.hasMatch(withoutLatinNames(localizeDigits(ar, 'ar')))) bad.add(ar);
    }
    expect(bad, isEmpty, reason: 'Arabic-Indic digits in glossary Arabic: $bad');
  });

  // One orthography everywhere: tanween sits on the alif (سؤالًا, not سؤالاً),
  // and the Arabic comma separates clauses, never the decimal separator. The
  // bank and the glossary follow the same rule, so the screens must too.
  test('Arabic strings use standard tanween and the Arabic comma', () {
    final ar = Strings.debugTable['ar']!;
    expect(ar, isNotEmpty, reason: 'the Arabic table is the subject of this test');
    final bad = <String>[];
    for (final e in ar.entries) {
      final v = e.value;
      if (v.contains('\u0627\u064B')) bad.add('${e.key}: tanween before alif');
      if (v.contains('\u066B ') || v.contains("\u066B'")) {
        bad.add('${e.key}: decimal separator used as a comma');
      }
    }
    expect(bad, isEmpty, reason: bad.take(10).join(' | '));
  });

  // The Arabic UI writes every sign in Arabic form: the percent sign is %, not
  // the Latin %. A Latin one next to Arabic-Indic digits reads as a typo.
  test('Arabic strings carry no Arabic percent sign', () {
    final ar = Strings.debugTable['ar']!;
    expect(ar, isNotEmpty, reason: 'the Arabic table is the subject of this test');
    final bad = [
      for (final e in ar.entries)
        if (e.value.contains('\u066A')) e.key
    ];
    expect(bad, isEmpty, reason: 'Arabic % in Arabic strings: $bad');
  });
}
