// A debug screenshot hook that can be reached in a release build is worse than
// a screen nobody has seen: a placeholder price could reach a paying customer.
// These checks fail if the guard is ever dropped from the source.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String _read(String path) => File(path).readAsStringSync();

void main() {
  test('the shot route is only followed behind kDebugMode', () {
    final app = _read('lib/app.dart');
    final branch = app.indexOf('router.push(shotRoute)');
    expect(branch, greaterThan(0), reason: 'the shot route push is still here');
    final before = app.substring(0, branch);
    final guard = before.lastIndexOf('} else if (');
    expect(guard, greaterThan(0));
    expect(before.substring(guard, branch).contains('kDebugMode'), isTrue,
        reason: 'the branch that follows the shot route must test kDebugMode');
  });

  test('shot route getters are release-safe', () {
    final shot = _read('lib/core/debug/shot_mode.dart');
    expect(shot.contains('get debugShotRoute => kDebugMode ?'), isTrue);
    expect(shot.contains('get debugShotDemoPaywall => kDebugMode &&'), isTrue);
  });

  test('the shipping paywall has no placeholder price path', () {
    // It had one until 2026-12-13: a kDebugMode map of four invented prices so an
    // emulator could screenshot a selling paywall. The frames it produced were
    // evidence of a screen the app never shows, and a debug branch inside the
    // shipping widget is one wrong flag away from rendering a fake price to a
    // buyer. Prices now come only from the store gateway, and a test that wants
    // plan cards supplies its own offering.
    final paywall = _read('lib/features/paywall/paywall_page.dart');
    expect(paywall.contains('_demoPrices'), isFalse,
        reason: 'a placeholder price map is back in the shipping paywall');
    expect(paywall.contains('4.99'), isFalse,
        reason: 'a hard-coded price is back in the shipping paywall');
    expect(paywall.contains('priceString'), isTrue,
        reason: 'the paywall has to read its prices from the store gateway');
  });
}
