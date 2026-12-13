// The store answers and the code must not drift. The ads question is the one
// that bites: the day adsEnabled flips true, a Data Safety form that still says
// the advertising ID is not collected becomes a false declaration, in a form a
// person fills by hand.
//
// docs/store/data-safety.md carries an ACTIVE line, and this test fails if it
// disagrees with AppConfig.adsEnabled. Flipping ads is therefore two edits in
// one commit, and the lane notices if only one was made.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the store answers match the ads flag', () {
    final cfg = File('lib/core/config/app_config.dart').readAsStringSync();
    final on = RegExp(r'adsEnabled\s*=\s*true').hasMatch(cfg);
    final doc = File('docs/store/data-safety.md').readAsStringSync();

    final m = RegExp(r'^ACTIVE: ads-(on|off)$', multiLine: true).firstMatch(doc);
    expect(m, isNotNull,
        reason: 'docs/store/data-safety.md has no "ACTIVE: ads-on|ads-off" '
            'line, so nothing states which answer set is in force');

    final declared = m!.group(1) == 'on';
    expect(declared, on,
        reason: on
            ? 'AppConfig.adsEnabled is true but the store answers still say ads '
                'are off: the advertising-ID declaration is now false. Update '
                'docs/store/data-safety.md and the Play form together.'
            : 'docs/store/data-safety.md says ads are on while adsEnabled is '
                'false: the answers claim collection the app does not do.');

    // The two answer sets must both be present, so a flip has something to
    // point at rather than a sentence to write from memory.
    expect(doc.contains('## Answers with ads off'), isTrue);
    expect(doc.contains('## Answers with ads on'), isTrue);
  });
}
