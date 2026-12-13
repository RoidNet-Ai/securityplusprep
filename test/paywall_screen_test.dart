// The purchase screen has to be reachable and show real plan cards even on a
// device with no store: the emulator screenshot run opens it through the debug
// shot route, and that path is what these tests cover.
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:securityplusprep/app.dart';
import 'package:securityplusprep/core/debug/shot_mode.dart';
import 'package:securityplusprep/core/billing/billing.dart';
import 'package:securityplusprep/core/billing/store.dart';
import 'package:securityplusprep/core/state/app_state.dart';

Future<void> _boot(WidgetTester tester, String locale) async {
  // The default test surface is 800x600, which puts the paywall's button and
  // terms below the fold; a lazy ListView never builds them there. Use a phone.
  tester.view.physicalSize = const Size(900, 3600);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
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
      overrides: [
        prefsProvider.overrideWithValue(prefs),
        storeGatewayProvider.overrideWithValue(_FakeStore()),
      ],
      child: const CdlPrepApp(),
    ),
  );
  await tester.pumpAndSettle();
}


/// A store the test owns: four plans at fixed prices, no network, no account.
/// This is what the frame and the purchase path are rendered from, now that the
/// paywall no longer carries a debug branch that invented prices.
class _FakeStore implements StoreGateway {
  @override
  bool get configured => true;

  @override
  Future<void> configure() async {}

  @override
  Future<bool> hasEntitlement() async => false;

  @override
  Future<StoreOfferings?> loadOfferings() async => const StoreOfferings(plans: [
        StorePlan(
            id: 'pro_weekly', kind: BillingConfig.weekly,
            priceString: r'$4.99', price: 4.99, currency: 'USD'),
        StorePlan(
            id: 'pro_monthly', kind: BillingConfig.monthly,
            priceString: r'$12.99', price: 12.99, currency: 'USD'),
        StorePlan(
            id: 'pro_yearly', kind: BillingConfig.yearly,
            priceString: r'$59.99', price: 59.99, currency: 'USD'),
        StorePlan(
            id: 'pro_lifetime', kind: BillingConfig.lifetime,
            priceString: r'$149.99', price: 149.99, currency: 'USD'),
      ]);

  @override
  Future<PurchaseOutcome> buy(StorePlan plan) async => PurchaseOutcome.success;

  @override
  Future<bool> restore() async => false;

  @override
  void onEntitlementChanged(void Function(bool pro) listener) {}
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
    expect(find.text('Restore purchases'), findsOneWidget,
        reason: 'the store is configured here, so restoring is a real action');
    expect(find.textContaining('renew automatically at the price'),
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
