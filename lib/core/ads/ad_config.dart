import 'package:flutter/foundation.dart';

/// The AdMob identifiers this app is wired to, read from its own record on
/// account pub-1953373847953177.
///
/// They are committed here. Before this, the unit ids only arrived as
/// --dart-define at build time with Google's test ids behind them, and the
/// debug build type forced the test application id, so a plain build served
/// test ads and reported no revenue while looking wired. There is no fallback
/// now: [isConfigured] is what the rest of the app reads, and an id that is
/// missing, malformed or Google's test publisher turns ads off.
class AdConfig {
  AdConfig._();

  /// Google's test publisher. Nothing in this app may point at it.
  static const String testPublisher = 'ca-app-pub-3940256099942544';

  /// The app records: securityplusprep, Android
  /// ca-app-pub-1953373847953177~2526041548 and iOS
  /// ca-app-pub-1953373847953177~5811001237.
  static const String androidAppId = 'ca-app-pub-1953373847953177~2526041548';
  static const String iosAppId = 'ca-app-pub-1953373847953177~5811001237';

  /// The Banner unit of each record. Only the Banner placement is used.
  static const String androidBannerUnitId =
      'ca-app-pub-1953373847953177/2142898166';
  static const String iosBannerUnitId = 'ca-app-pub-1953373847953177/9558674554';

  /// True on iOS when tracking permission was not granted: request
  /// non-personalised ads only.
  static bool nonPersonalized = false;

  static bool get isIos => defaultTargetPlatform == TargetPlatform.iOS;

  static String get appId => isIos ? iosAppId : androidAppId;

  static String get bannerUnitId =>
      isIos ? iosBannerUnitId : androidBannerUnitId;

  /// True only when every identifier this app uses is a real one.
  static bool get isConfigured =>
      isReal(androidAppId) &&
      isReal(iosAppId) &&
      isReal(androidBannerUnitId) &&
      isReal(iosBannerUnitId);

  static final RegExp _shape = RegExp(r'^ca-app-pub-\d{16}[~/]\d+$');

  /// A real AdMob id: the publisher and unit shape, and not the test publisher.
  static bool isReal(String id) =>
      _shape.hasMatch(id) && !id.startsWith(testPublisher);
}
