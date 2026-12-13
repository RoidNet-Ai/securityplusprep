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

/// The only writer for the two values above: the launch extras and the
/// first-run gate both go through it.
void setShotRoute(String? route) {
  _shotRoute = route;
  _shotDemoPaywall = route == '/paywall';
}
Future<void> applyShotExtras(SharedPreferences prefs) async {
  if (!kDebugMode) return;
  try {
    const channel = MethodChannel('roidnet/launch');
    final extras = await channel.invokeMapMethod<String, Object?>('extras');
    if (extras == null || extras['shot'] != true) return;
    final locale = (extras['shot_locale'] as String?) ?? 'en';
    setShotRoute(extras['shot_route'] as String?);
    await prefs.setString(
      'progress_v1',
      jsonEncode({
        'onboarded': true,
        'disclaimerAccepted': true,
        'welcomeShown': true,
        'firstPaywallShown': true,
        'themeCode': (extras['shot_theme'] as String?) ?? 'dark',
        'localeCode': locale,
        'dailyGoal': 20,
      }),
    );
  } on Exception {
    // No host channel (tests, release): nothing to seed.
  }
}
