// The purchase screen has to be reachable and show real plan cards even on a
// device with no store: the emulator screenshot run opens it through the debug
// shot route, and that path is what these tests cover.
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:securityplusprep/app.dart';
import 'package:securityplusprep/core/debug/shot_mode.dart';
import 'package:securityplusprep/core/state/app_state.dart';

Future<void> _boot(WidgetTester tester, String locale) async {
  SharedPreferences.setMockInitialValues({
    'progress_v1': jsonEncode({
      'onboarded': true,
      'disclaimerAccepted': true,
      'welcomeShown': true,
      'firstPaywallShown': true,
      'localeCode': locale,
    }),
  });
  final prefs = await SharedPreferences.getInstance();
  setShotRoute('/paywall');
  await tester.pumpWidget(
    ProviderScope(
      overrides: [prefsProvider.overrideWithValue(prefs)],
      child: const CdlPrepApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  tearDown(() {
    setShotRoute(null);
  });

  testWidgets('shot route opens the paywall with plan cards', (tester) async {
    await _boot(tester, 'en');
    expect(find.text('Weekly'), findsOneWidget);
    expect(find.text('Yearly'), findsOneWidget);
    expect(find.text('Lifetime'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
    expect(find.text('\$59.99'), findsOneWidget,
        reason: 'yearly card shows a price');
    expect(
        find.text(
            'Plans could not be loaded. Check your connection and try again.'),
        findsNothing,
        reason: 'the empty state must not show when cards are rendered');
    expect(find.text('Restore purchases'), findsNothing,
        reason: 'no store is configured here, so restoring would do nothing');
    expect(
        find.text(
            'Weekly, monthly and yearly plans renew automatically at the price '
            'shown until you cancel. Payment is charged to your store account. '
            'If it includes a free trial, you are charged when the trial ends '
            'unless you cancel before. The store shows the trial length and the '
            'charge date before you confirm. Manage or cancel any time in your '
            'store account settings.'),
        findsOneWidget,
        reason: 'the terms describe the plan actually selected');
  });

  testWidgets('paywall prices use Arabic-Indic digits in Arabic',
      (tester) async {
    await _boot(tester, 'ar');
    expect(find.text('\$٥٩٫٩٩'), findsOneWidget,
        reason: 'yearly price in Arabic-Indic digits');
  });
}
