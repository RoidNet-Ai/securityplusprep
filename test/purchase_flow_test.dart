// The purchase path is the one place a defect costs a refund and a complaint.
// These tests drive it end to end through a fake store that sits behind the
// same interface as the real one: pick a plan, the store answers, the
// entitlement is written, it survives a relaunch, restore brings it back, and a
// cancelled or failed purchase leaves the user exactly where they were.
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:securityplusprep/app.dart';
import 'package:securityplusprep/core/billing/billing.dart';
import 'package:securityplusprep/core/billing/store.dart';
import 'package:securityplusprep/core/state/app_state.dart';

const _plans = [
  StorePlan(
      id: 'p.weekly', kind: BillingConfig.weekly, priceString: r'$4.99', price: 4.99, currency: r'$'),
  StorePlan(
      id: 'p.monthly', kind: BillingConfig.monthly, priceString: r'$12.99', price: 12.99, currency: r'$'),
  StorePlan(
      id: 'p.yearly',
      kind: BillingConfig.yearly,
      priceString: r'$59.99',
      price: 59.99,
      currency: r'$'),
  StorePlan(
      id: 'p.lifetime', kind: BillingConfig.lifetime, priceString: r'$149.99', price: 149.99, currency: r'$'),
];

class FakeStore implements StoreGateway {
  FakeStore({
    this.outcome = PurchaseOutcome.success,
    bool owns = false,
    this.restoreFinds = true,
  }) : _pro = owns;

  final PurchaseOutcome outcome;
  final bool restoreFinds;
  bool _pro;
  int buys = 0;
  int restores = 0;
  void Function(bool)? _listener;

  @override
  bool get configured => true;

  @override
  Future<void> configure() async {}

  @override
  Future<bool> hasEntitlement() async => _pro;

  @override
  Future<StoreOfferings?> loadOfferings() async =>
      const StoreOfferings(plans: _plans);

  @override
  Future<PurchaseOutcome> buy(StorePlan plan) async {
    buys++;
    if (outcome == PurchaseOutcome.success) {
      _pro = true;
      _listener?.call(true);
    }
    return outcome;
  }

  @override
  Future<bool> restore() async {
    restores++;
    _pro = restoreFinds;
    if (_pro) _listener?.call(true);
    return _pro;
  }

  @override
  void onEntitlementChanged(void Function(bool pro) listener) {
    _listener = listener;
  }
}

Map<String, Object> _seeded({bool pro = false}) => {
      'progress_v1': jsonEncode({
        'onboarded': true,
        'disclaimerAccepted': true,
        'welcomeShown': true,
        'firstPaywallShown': true,
        'localeCode': 'en',
      }),
      'pro_cached': pro,
    };

/// Pumps the app and opens the paywall. The route is opened directly: the
/// settings row that leads here has its own test below, and every other test
/// in this file is about what the paywall does, not how it was reached.
Future<SharedPreferences> _openPaywall(
    WidgetTester tester, FakeStore store) async {
  // The default test surface is 800x600, and the paywall is a lazy list that
  // never builds what sits below the fold. Give it a tall phone.
  tester.view.physicalSize = const Size(900, 3600);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(ProviderScope(
    overrides: [
      prefsProvider.overrideWithValue(prefs),
      storeGatewayProvider.overrideWithValue(store),
    ],
    child: const CdlPrepApp(),
  ));
  await tester.pumpAndSettle();
  appRouter.push('/paywall');
  await tester.pumpAndSettle();
  expect(find.text('Unlock everything for your test'), findsOneWidget,
      reason: 'the paywall is open');
  return prefs;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues(_seeded()));

  testWidgets('a successful purchase unlocks and closes the paywall',
      (tester) async {
    final store = FakeStore();
    final prefs = await _openPaywall(tester, store);

    expect(find.text('Unlock everything for your test'), findsOneWidget);
    expect(find.text(r'$59.99'), findsOneWidget);

    await tester.tap(find.text('Yearly'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(store.buys, 1);
    expect(prefs.getBool('pro_cached'), isTrue,
        reason: 'the entitlement is written where a relaunch reads it');
    expect(find.text('Unlock everything for your test'), findsNothing,
        reason: 'the paywall closes itself once the entitlement is active');
  });

  testWidgets('the entitlement survives a relaunch', (tester) async {
    final store = FakeStore(owns: true);
    tester.view.physicalSize = const Size(900, 3600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues(_seeded(pro: true));
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        prefsProvider.overrideWithValue(prefs),
        storeGatewayProvider.overrideWithValue(store),
      ],
      child: const CdlPrepApp(),
    ));
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
        tester.element(find.byType(CdlPrepApp)));
    expect(container.read(billingProvider).pro, isTrue);
    expect(container.read(billingProvider).gating, isFalse);
    appRouter.go('/settings');
    await tester.pumpAndSettle();
    expect(find.text('Pro is active'), findsOneWidget,
        reason: 'a Pro user sees the active row, not an upgrade offer');
  });

  testWidgets('restore brings a purchase back on a fresh install',
      (tester) async {
    final store = FakeStore(owns: false, restoreFinds: true);
    final prefs = await _openPaywall(tester, store);

    final restore = find.text('Restore purchases');
    expect(restore, findsWidgets, reason: 'the paywall offers restore');
    await tester.tap(restore.last);
    await tester.pumpAndSettle();

    expect(store.restores, 1);
    expect(prefs.getBool('pro_cached'), isTrue,
        reason: 'a restored purchase is written where a relaunch reads it');
    expect(find.text('Unlock everything for your test'), findsNothing,
        reason: 'the paywall closes itself once the entitlement is active');
  });

  testWidgets('a cancelled purchase changes nothing and says nothing',
      (tester) async {
    final store = FakeStore(outcome: PurchaseOutcome.cancelled);
    final prefs = await _openPaywall(tester, store);

    await tester.tap(find.text('Yearly'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(store.buys, 1);
    expect(prefs.getBool('pro_cached'), isNot(true));
    expect(find.text('Unlock everything for your test'), findsOneWidget,
        reason: 'the user stays where they were');
    expect(
        find.text(
            'The purchase did not go through. You have not been charged.'),
        findsNothing,
        reason: 'backing out is not a failure and needs no message');
  });

  testWidgets('the Pro row in settings opens the paywall', (tester) async {
    final store = FakeStore();
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        prefsProvider.overrideWithValue(prefs),
        storeGatewayProvider.overrideWithValue(store),
      ],
      child: const CdlPrepApp(),
    ));
    await tester.pumpAndSettle();
    appRouter.go('/settings');
    await tester.pumpAndSettle();
    final pro = find.text('Upgrade to Pro');
    expect(pro, findsOneWidget, reason: 'settings offers the upgrade');
    await tester.tap(pro);
    await tester.pumpAndSettle();
    expect(find.text('Unlock everything for your test'), findsOneWidget);
  });

  testWidgets('a failed purchase keeps the user on the paywall with a reason',
      (tester) async {
    final store = FakeStore(outcome: PurchaseOutcome.failed);
    final prefs = await _openPaywall(tester, store);

    await tester.tap(find.text('Yearly'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(prefs.getBool('pro_cached'), isNot(true));
    expect(find.text('Unlock everything for your test'), findsOneWidget);
    expect(
        find.text(
            'The purchase did not go through. You have not been charged.'),
        findsOneWidget,
        reason: 'the user needs to know nothing was charged and can retry');
  });
}
