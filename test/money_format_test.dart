// A derived price has to be right in currencies that are not USD.
//
// The paywall builds a per-week and per-month figure itself from the store's price.
// It used to do that with toStringAsFixed(2), which gives every currency two
// decimals: the yen has none and the Kuwaiti dinar has three, so the figure was
// wrong in both, on the screen where a buyer decides to pay. A USD-only test would
// have passed all night, so the cases below are deliberately not USD.
import 'package:flutter_test/flutter_test.dart';

import 'package:securityplusprep/core/l10n/money.dart';

void main() {
  test('the decimals come from the currency, not from a fixed two', () {
    // USD: two decimals.
    expect(formatMoney(1.15, 'USD', 'en'), 'USD 1.15');
    // JPY: no minor unit, so no decimal point at all.
    final yen = formatMoney(1200, 'JPY', 'en');
    expect(yen, isNot(contains('.')),
        reason: 'the yen has no minor unit, so a decimal point is a price that '
            'does not exist: $yen');
    // KWD: three decimals, and the third one has to survive.
    final dinar = formatMoney(1.234, 'KWD', 'en');
    expect(dinar.split('.').last.length, 3,
        reason: 'the Kuwaiti dinar has three decimals: $dinar');
  });

  test('a derived figure is marked approximate and the store price is not', () {
    // The app works this number out; the store quotes the other one. A buyer must
    // not read our arithmetic as the charge.
    expect(formatMoney(1.15, 'USD', 'en', approximate: true), startsWith('\u2248'));
    expect(formatMoney(1.15, 'USD', 'en'), isNot(startsWith('\u2248')));
  });

  test('Arabic writes the amount in Arabic-Indic digits', () {
    final arabic = formatMoney(1.15, 'USD', 'ar');
    expect(RegExp(r'[0-9]').hasMatch(arabic), isFalse,
        reason: 'Latin digits on an Arabic screen: $arabic');
    expect(arabic.contains('\u0661'), isTrue,
        reason: 'the amount should use Arabic-Indic digits: $arabic');
  });
}
