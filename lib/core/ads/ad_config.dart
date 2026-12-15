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

  /// The Banner unit of each record.
  static const String androidBannerUnitId =
      'ca-app-pub-1953373847953177/2142898166';
  static const String iosBannerUnitId = 'ca-app-pub-1953373847953177/9558674554';

  /// The Rewarded unit of each record: watching one unlocks 10 more
  /// questions in a domain (see AppConfig.rewardedUnlockCount).
  static const String androidRewardedUnitId =
      'ca-app-pub-1953373847953177/6993714254';
  static const String iosRewardedUnitId =
      'ca-app-pub-1953373847953177/2717934030';

  /// Interstitial and app-open units of each record, shown by
  /// FullScreenAds at natural breaks. The native unit id is recorded
  /// here so it lives in one place; no native ad is shown.
  static const String androidInterstitialUnitId =
      'ca-app-pub-1953373847953177/7203653153';
  static const String iosInterstitialUnitId =
      'ca-app-pub-1953373847953177/8245592880';
  static const String androidAppOpenUnitId =
      'ca-app-pub-1953373847953177/7012081463';
  static const String iosAppOpenUnitId =
      'ca-app-pub-1953373847953177/7778689025';
  static const String androidNativeUnitId =
      'ca-app-pub-1953373847953177/1029447842';
  static const String iosNativeUnitId =
      'ca-app-pub-1953373847953177/5489060898';

  /// True on iOS when tracking permission was not granted: request
  /// non-personalised ads only.
  static bool nonPersonalized = false;

  static bool get isIos => defaultTargetPlatform == TargetPlatform.iOS;

  /// Emulator proof builds only (--dart-define=TEST_ADS=true): Google's
  /// test units, which always fill, so a device run can prove every
  /// format loads, shows and dismisses. Release workflows never pass
  /// this define, and the shipped APK carries only the real units above.
  static const bool testAds = bool.fromEnvironment('TEST_ADS');

  static const String _testBanner =
      'ca-app-pub-3940256099942544/6300978111';
  static const String _testInterstitial =
      'ca-app-pub-3940256099942544/1033173712';
  static const String _testAppOpen =
      'ca-app-pub-3940256099942544/9257395921';
  static const String _testRewarded =
      'ca-app-pub-3940256099942544/5224354917';
  static const String _testNative =
      'ca-app-pub-3940256099942544/2247696110';

  static String get appId => isIos ? iosAppId : androidAppId;

  static String get bannerUnitId => testAds
      ? _testBanner
      : (isIos ? iosBannerUnitId : androidBannerUnitId);

  static String get rewardedUnitId => testAds
      ? _testRewarded
      : (isIos ? iosRewardedUnitId : androidRewardedUnitId);

  static String get interstitialUnitId => testAds
      ? _testInterstitial
      : (isIos ? iosInterstitialUnitId : androidInterstitialUnitId);

  static String get appOpenUnitId => testAds
      ? _testAppOpen
      : (isIos ? iosAppOpenUnitId : androidAppOpenUnitId);

  static String get nativeUnitId => testAds
      ? _testNative
      : (isIos ? iosNativeUnitId : androidNativeUnitId);

  /// True only when every identifier this app uses is a real one.
  static bool get isConfigured =>
      testAds ||
      isReal(androidAppId) &&
      isReal(iosAppId) &&
      isReal(androidBannerUnitId) &&
      isReal(iosBannerUnitId) &&
      isReal(androidRewardedUnitId) &&
      isReal(iosRewardedUnitId) &&
      isReal(androidInterstitialUnitId) &&
      isReal(iosInterstitialUnitId) &&
      isReal(androidAppOpenUnitId) &&
      isReal(iosAppOpenUnitId) &&
      isReal(androidNativeUnitId) &&
      isReal(iosNativeUnitId);

  static final RegExp _shape = RegExp(r'^ca-app-pub-\d{16}[~/]\d+$');

  /// A real AdMob id: the publisher and unit shape, and not the test publisher.
  static bool isReal(String id) =>
      _shape.hasMatch(id) && !id.startsWith(testPublisher);
}
