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

  test('placeholder prices are empty in a release build', () {
    final paywall = _read('lib/features/paywall/paywall_page.dart');
    final decl = paywall.indexOf('_demoPrices = kDebugMode');
    expect(decl, greaterThan(0),
        reason: 'the demo price map must be defined through kDebugMode');
    final demo = paywall.indexOf('bool get _demo =>');
    expect(demo, greaterThan(0));
    expect(paywall.substring(demo, demo + 120).contains('kDebugMode'), isTrue);
    expect(paywall.substring(demo, demo + 160).contains('isNotEmpty'), isTrue,
        reason: 'the demo path must also require a non-empty price map');
  });
}
