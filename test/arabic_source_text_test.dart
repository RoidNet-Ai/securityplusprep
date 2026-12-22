// Arabic screens must not show leftover English prose from a question's
// source citation, and the open/locked counts on home and practice rows
// must not use free/discount wording (store-image rule, 2026-12-21).
import 'package:flutter_test/flutter_test.dart';
import 'package:securityplusprep/core/l10n/source_text.dart';
import 'package:securityplusprep/core/l10n/strings.dart';

void main() {
  test('Arabic source display translates the English prose fragments', () {
    final ar = localizedSource(
      'SY0-801 objective 2.6 (AI threats and vulnerabilities); '
      'original wording',
      'ar',
    );
    expect(ar, isNot(contains('original wording')));
    expect(ar, contains('صياغة أصلية'));
    expect(ar, contains('الهدف 2.6'));

    final domain = localizedSource(
      'SY0-801 domain 4 (Security Operations); vendor docs',
      'ar',
    );
    expect(domain, contains('المجال 4'));
    expect(domain, isNot(contains('vendor docs')));

    final own = localizedSource('RoidNet original practice question', 'ar');
    expect(own, 'سؤال تدريب أصلي');

    final es = localizedSource(
      'SY0-801 objective 2.6 (AI threats and vulnerabilities); '
      'original wording',
      'es',
    );
    expect(es, isNot(contains('original wording')));
    expect(es, contains('redacción original'));

    // English keeps the citation exactly as stored.
    const raw = 'SY0-801 objective 2.6 (x); original wording';
    expect(localizedSource(raw, 'en'), raw);
  });

  test('open/locked counts carry no free wording in any locale', () {
    final table = Strings.debugTable;
    expect(table['ar']!['freeLockedCounts'], isNot(contains('مجاني')));
    // Strip the {free}/{locked} placeholders before checking the wording.
    final en = table['en']!['freeLockedCounts']!
        .replaceAll(RegExp(r'\{\w+\}'), '')
        .toLowerCase();
    expect(en, isNot(contains('free')));
    expect(table['es']!['freeLockedCounts'], isNot(contains('gratis')));
  });
}
