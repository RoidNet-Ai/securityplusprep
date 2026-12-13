import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'revenuecat_store.dart';
import 'store.dart';

import '../state/app_state.dart';

/// RevenueCat public SDK keys are passed at build time, for example
/// `--dart-define=RC_ANDROID_KEY=goog_xxx --dart-define=RC_IOS_KEY=appl_xxx`.
/// Without a key for the current platform billing stays off: nothing is
/// gated and no paywall is shown, so a build without keys never locks users.
class BillingConfig {
  BillingConfig._();

  static const String androidKey = String.fromEnvironment('RC_ANDROID_KEY');
  static const String iosKey = String.fromEnvironment('RC_IOS_KEY');

  /// Entitlement identifier configured in RevenueCat.
  static const String entitlement = 'pro';

  /// Offering identifier of the one-time welcome offer (optional).
  static const String welcomeOffering = 'welcome';

  static String get apiKey {
    if (kIsWeb) return '';
    return defaultTargetPlatform == TargetPlatform.iOS ? iosKey : androidKey;
  }

  /// Store product ids follow com.roidnet.securityplusprep.`<product>`. Matching is done
  /// with "contains" because Google appends the base plan to subscription ids.
  static const String weekly = 'pro_weekly';
  static const String monthly = 'pro_monthly';
  static const String yearly = 'pro_yearly';
  static const String lifetime = 'pro_lifetime';

  /// The plan kinds the paywall orders and labels.
  static const List<String> kinds = [weekly, monthly, yearly, lifetime];
}

class BillingState {
  const BillingState({
    this.configured = false,
    this.pro = false,
    this.current,
    this.welcome,
    this.loading = false,
    this.error,
  });

  final bool configured;
  final bool pro;
  final StoreOfferings? current;
  final StoreOfferings? welcome;
  final bool loading;
  final String? error;

  /// True when free-tier limits and paywalls apply.
  bool get gating => configured && !pro;

  BillingState copyWith({
    bool? configured,
    bool? pro,
    StoreOfferings? current,
    StoreOfferings? welcome,
    bool? loading,
    String? error,
    bool clearError = false,
  }) =>
      BillingState(
        configured: configured ?? this.configured,
        pro: pro ?? this.pro,
        current: current ?? this.current,
        welcome: welcome ?? this.welcome,
        loading: loading ?? this.loading,
        error: clearError ? null : (error ?? this.error),
      );
}

class BillingNotifier extends Notifier<BillingState> {
  static const _proKey = 'pro_cached';

  @override
  BillingState build() {
    final prefs = ref.watch(prefsProvider);
    Future.microtask(_init);
    return BillingState(pro: prefs.getBool(_proKey) ?? false);
  }

  StoreGateway get _store => ref.read(storeGatewayProvider);

  void _setPro(bool pro) {
    ref.read(prefsProvider).setBool(_proKey, pro);
    state = state.copyWith(pro: pro);
  }

  Future<void> _init() async {
    try {
      await _store.configure();
      if (!_store.configured) return;
      state = state.copyWith(configured: true);
      _store.onEntitlementChanged(_setPro);
      _setPro(await _store.hasEntitlement());
      await refreshOfferings();
    } catch (_) {
      state = state.copyWith(error: 'init');
    }
  }

  Future<void> refreshOfferings() async {
    if (!state.configured) return;
    state = state.copyWith(loading: true, clearError: true);
    try {
      final offerings = await _store.loadOfferings();
      state = state.copyWith(
        current: offerings,
        welcome: offerings?.welcome == null
            ? null
            : StoreOfferings(plans: offerings!.welcome!),
        loading: false,
      );
    } catch (_) {
      state = state.copyWith(loading: false, error: 'offerings');
    }
  }

  /// Returns true when the purchase unlocked pro.
  Future<bool> buy(StorePlan plan) async {
    state = state.copyWith(loading: true, clearError: true);
    final outcome = await _store.buy(plan);
    switch (outcome) {
      case PurchaseOutcome.success:
        _setPro(await _store.hasEntitlement());
        state = state.copyWith(loading: false);
        return state.pro;
      case PurchaseOutcome.cancelled:
        state = state.copyWith(loading: false);
        return false;
      case PurchaseOutcome.failed:
        state = state.copyWith(loading: false, error: 'purchase');
        return false;
    }
  }

  Future<bool> restore() async {
    if (!state.configured) return false;
    state = state.copyWith(loading: true, clearError: true);
    try {
      final pro = await _store.restore();
      _setPro(pro);
      state = state.copyWith(loading: false);
      return pro;
    } catch (_) {
      state = state.copyWith(loading: false, error: 'restore');
      return false;
    }
  }
}

/// Overridden with a fake in tests so the whole purchase path can run without
/// a store, a device or an account.
final storeGatewayProvider =
    Provider<StoreGateway>((ref) => RevenueCatStore());

final billingProvider =
    NotifierProvider<BillingNotifier, BillingState>(BillingNotifier.new);
