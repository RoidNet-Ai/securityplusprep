// A test that walks a scrolling screen has to reach the bottom of it. A lazy
// list does not build what is below the fold, so an assertion that passes on
// the top of the screen proves nothing about the rest of it.
//
// This one does not name a label, because naming one was the first version's
// mistake: it looked for the manifest title while the screen renders the string
// table's short label, so it asserted against a string that appears nowhere.
// It asks the scroll view instead: is there content below the fold, and does
// reaching the bottom build something that was not built at the top.
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:securityplusprep/app.dart';
import 'package:securityplusprep/core/state/app_state.dart';

void main() {
  testWidgets('the home list is walked to its last card', (tester) async {
    SharedPreferences.setMockInitialValues({
      'progress_v1': jsonEncode({
        'onboarded': true,
        'disclaimerAccepted': true,
        'welcomeShown': true,
        'firstPaywallShown': true,
        'localeCode': 'en',
      }),
    });
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [prefsProvider.overrideWithValue(prefs)],
        child: const CdlPrepApp(),
      ),
    );
    // The bank loads from an asset, so give the first frame time to arrive
    // before asking what is on the screen.
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    final scrollables = find.byType(Scrollable);
    expect(scrollables, findsWidgets,
        reason: 'the home screen rendered no scroll view, so this test is '
            'looking at the wrong screen and would pass over nothing');
    final position = tester.state<ScrollableState>(scrollables.first).position;

    expect(position.maxScrollExtent, greaterThan(0),
        reason: 'the home page has no content below the fold, so there is '
            'nothing for this test to walk; if the layout changed, rewrite it');

    Set<String?> texts() => tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data)
        .toSet();

    final atTop = texts();
    position.jumpTo(position.maxScrollExtent);
    await tester.pumpAndSettle();
    final atBottom = texts();

    expect(position.pixels, position.maxScrollExtent,
        reason: 'the bottom of the home list must be reachable');
    expect(atBottom.difference(atTop), isNotEmpty,
        reason: 'scrolling to the bottom built nothing that was not already '
            'built at the top, so nothing below the fold was tested');
  });
}
