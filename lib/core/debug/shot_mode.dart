import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Debug-only: a launch intent can pre-seed the app so an emulator run starts
/// on a real screen instead of the onboarding. Release builds never call this,
/// and the platform channel is absent outside the app, so the guard plus the
/// catch is enough.

/// Route a debug screenshot run should open once it is past onboarding.
/// Null in every normal launch, and null in release builds even if something
/// managed to set the backing field: the getter is the only way to read it.
String? _shotRoute;
String? get debugShotRoute => kDebugMode ? _shotRoute : null;

/// True when this launch is a debug screenshot run that opens the paywall, so
/// the paywall can show placeholder plan cards without a store.
bool _shotDemoPaywall = false;
bool get debugShotDemoPaywall => kDebugMode && _shotDemoPaywall;

/// The only writer for the two values above: the launch extras set them, and
/// the first-run gate clears the route once it has followed it. Clearing the
/// route must not clear the paywall flag, or the paywall loses its placeholder
/// cards the moment it opens.
void setShotRoute(String? route) {
  _shotRoute = route;
  _shotDemoPaywall = route == '/paywall';
}

void clearShotRoute() {
  _shotRoute = null;
}
Future<void> applyShotExtras(SharedPreferences prefs) async {
  if (!kDebugMode) return;
  try {
    const channel = MethodChannel('roidnet/launch');
    final extras = await channel.invokeMapMethod<String, Object?>('extras');
    if (extras == null || extras['shot'] != true) return;
    final locale = (extras['shot_locale'] as String?) ?? 'en';
    setShotRoute(extras['shot_route'] as String?);
    // Merge over whatever history is already in prefs. Writing a fresh map
    // here would throw away the answered history a capture run seeds, and the
    // stats screen would photograph as empty no matter what was seeded.
    Map<String, dynamic> merged = <String, dynamic>{};
    final existing = prefs.getString('progress_v1');
    if (existing != null) {
      try {
        final decoded = jsonDecode(existing);
        if (decoded is Map<String, dynamic>) merged = Map.of(decoded);
      } on FormatException {
        // An unreadable value is replaced, not merged into.
      }
    }
    merged.addAll(<String, dynamic>{
      'onboarded': true,
      'disclaimerAccepted': true,
      'welcomeShown': true,
      'firstPaywallShown': true,
      'themeCode': (extras['shot_theme'] as String?) ?? 'dark',
      'localeCode': locale,
      'dailyGoal': 20,
    });
    await prefs.setString('progress_v1', jsonEncode(merged));
    // The banner collapses for a subscriber (see core/ads/banner_ad_bar.dart),
    // so a capture run marks the entitlement cached. Without this every shell
    // screen photographs with Google's test banner across the bottom, which is
    // not a frame that can go in a store listing. The key is BillingState's
    // cached-Pro flag; a real entitlement check still runs and still wins.
    await prefs.setBool('pro_cached', true);
  } on Exception {
    // No host channel (tests, release): nothing to seed.
  }
}
