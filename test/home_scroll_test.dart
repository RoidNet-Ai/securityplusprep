// A test that walks a scrolling screen has to reach the bottom of it. A lazy
// list does not build what is below the fold, so an assertion that passes on
// the top of the screen proves nothing about the rest of it, and an assertion
// that expects something to be absent passes for the wrong reason when the
// widget was never built at all.
//
// This test states the fold explicitly: the last domain card is not built on
// the default test surface, and it is found after scrolling. If the home list
// ever stops being lazy, the first assertion fails and says so rather than
// letting the second one quietly become a test of the top of the page.
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:securityplusprep/app.dart';
import 'package:securityplusprep/core/l10n/strings.dart';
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
    await tester.pumpAndSettle();

    // The label comes from the string table, not the manifest title, so ask the
    // table rather than hard-coding a title that can drift from it.
    final lastCard = find.text(Strings('en').t('cat_d5'));
    expect(lastCard, findsNothing,
        reason: 'the last domain card is expected below the fold on the '
            'default surface; if it is already built, this test is no longer '
            'checking a scroll and should be rewritten');

    // Drag the list itself rather than hunting for the Scrollable: the finder
    // for it is brittle, and the point of the test is the bottom of the page,
    // not the widget tree above it.
    for (var i = 0; i < 20 && lastCard.evaluate().isEmpty; i++) {
      await tester.drag(find.byType(ListView), const Offset(0, -400));
      await tester.pumpAndSettle();
    }

    expect(lastCard, findsOneWidget,
        reason: 'the bottom of the home list must be reachable and rendered');
  });
}
