import 'dart:io';

import 'package:securityplusprep/core/ads/ad_config.dart';
import 'package:securityplusprep/core/ads/ads_init.dart';
import 'package:flutter_test/flutter_test.dart';

/// The ads path is only real if the identifiers are, and the fleet has 49 apps
/// where the SDK never initialised and nothing failed. These tests fail when an
/// id is absent, is Google's test publisher, or is wired into one place and not
/// the others, and they drive the bootstrap through a refusal and a success.
void main() {
  group('the committed identifiers are real', () {
    test('every id is a real AdMob id, not the test publisher', () {
      expect(
        AdConfig.isReal(AdConfig.androidAppId),
        isTrue,
        reason: 'android app id: ${AdConfig.androidAppId}',
      );
      expect(
        AdConfig.isReal(AdConfig.iosAppId),
        isTrue,
        reason: 'ios app id: ${AdConfig.iosAppId}',
      );
      expect(
        AdConfig.isReal(AdConfig.androidBannerUnitId),
        isTrue,
        reason: 'android banner unit: ${AdConfig.androidBannerUnitId}',
      );
      expect(
        AdConfig.isReal(AdConfig.iosBannerUnitId),
        isTrue,
        reason: 'ios banner unit: ${AdConfig.iosBannerUnitId}',
      );
      expect(
        AdConfig.androidRewardedUnitId,
        'ca-app-pub-1953373847953177/6993714254',
      );
      expect(
        AdConfig.iosRewardedUnitId,
        'ca-app-pub-1953373847953177/2717934030',
      );
      for (final id in [
        AdConfig.androidInterstitialUnitId,
        AdConfig.iosInterstitialUnitId,
        AdConfig.androidAppOpenUnitId,
        AdConfig.iosAppOpenUnitId,
        AdConfig.androidNativeUnitId,
        AdConfig.iosNativeUnitId,
      ]) {
        expect(AdConfig.isReal(id), isTrue, reason: id);
      }
      expect(AdConfig.isConfigured, isTrue);
    });

    test('an absent, malformed or test id is refused', () {
      expect(AdConfig.isReal(''), isFalse);
      expect(
        AdConfig.isReal('ca-app-pub-3940256099942544/6300978111'),
        isFalse,
      );
      expect(AdConfig.isReal('ca-app-pub-1953373847953177~'), isFalse);
      expect(AdConfig.isReal('not-an-id'), isFalse);
    });

    test('Android gets the id through the placeholder, from the property', () {
      final props = File('android/gradle.properties').readAsStringSync();
      expect(
        props,
        contains('ADMOB_APP_ID_ANDROID=${AdConfig.androidAppId}'),
        reason: 'the app id is not in android/gradle.properties',
      );

      final gradle = File('android/app/build.gradle.kts').readAsStringSync();
      expect(gradle, contains('ADMOB_APP_ID_ANDROID'));
      expect(
        gradle,
        contains('manifestPlaceholders["admobAppId"] = admobAppId'),
        reason: 'the placeholder is not set for every build type',
      );
      expect(
        gradle,
        contains('ca-app-pub-3940256099942544'),
        reason: 'the build does not refuse the test publisher',
      );

      final manifest = File('android/app/src/main/AndroidManifest.xml')
          .readAsStringSync();
      expect(manifest, contains('com.google.android.gms.ads.APPLICATION_ID'));
      expect(
        manifest,
        contains(r'android:value="${admobAppId}"'),
        reason: 'the manifest does not read the placeholder',
      );
    });

    test('iOS gets the id from the xcconfig through Info.plist', () {
      final cfg = File('ios/Flutter/AdMob.xcconfig').readAsStringSync();
      expect(cfg, contains('ADMOB_APP_ID = ${AdConfig.iosAppId}'));

      final plist = File('ios/Runner/Info.plist').readAsStringSync();
      expect(plist, contains('<key>GADApplicationIdentifier</key>'));
      expect(plist, contains(r'<string>$(ADMOB_APP_ID)</string>'));

      for (final f in [
        'ios/Flutter/Debug.xcconfig',
        'ios/Flutter/Release.xcconfig',
      ]) {
        expect(
          File(f).readAsStringSync(),
          contains('#include "AdMob.xcconfig"'),
          reason: '$f does not include the AdMob id',
        );
      }
    });
  });

  // ATT was removed fleet-wide: no AppTrackingTransparency, no prompt, no
  // NSUserTrackingUsageDescription. This test used to demand all three, so it went red
  // the moment they went; asserting the absence instead means a build that quietly
  // puts ATT back fails here rather than shipping a prompt nobody asked for.
  test('the ads SDK initialises without asking for tracking permission', () {
    final src = File('lib/core/ads/ads_init.dart').readAsStringSync();
    expect(src, isNot(contains('AppTrackingTransparency')));
    expect(
      src,
      isNot(contains('requestTrackingAuthorization')),
      reason: 'no ATT prompt: ads are non-personalised and no tracking is asked for',
    );
    final plist = File('ios/Runner/Info.plist').readAsStringSync();
    expect(plist, contains('SKAdNetworkItems'));
    expect(
      plist,
      contains('cstr6suwn9.skadnetwork'),
      reason: 'Google SKAdNetwork id present',
    );
    expect(
      plist,
      isNot(contains('NSUserTrackingUsageDescription')),
      reason:
          'a usage description with no prompt behind it is a review liability',
    );
  });

  group('the bootstrap refuses instead of erroring', () {
    setUp(() {
      AdsInit.adsReady.value = false;
      AdsInit.error = null;
    });

    test(
      'an unconfigured build turns ads off and never touches the SDK',
      () async {
        var asked = false;
        var initialised = false;
        final state = await AdsInit.start(
          configured: false,
          askConsent: () async {
            asked = true;
            return true;
          },
          initialize: () async {
            initialised = true;
          },
        );
        expect(state, AdsState.unconfigured);
        expect(asked, isFalse);
        expect(initialised, isFalse);
        expect(AdsInit.adsReady.value, isFalse);
      },
    );

    test('an initialize that fails leaves ads off and records why', () async {
      final state = await AdsInit.start(
        configured: true,
        askConsent: () async => true,
        initialize: () async => throw StateError('Missing application ID'),
      );
      expect(state, AdsState.initFailed);
      expect(AdsInit.adsReady.value, isFalse);
      expect(AdsInit.error, contains('Missing application ID'));
      expect(AdsInit.logLine, contains('initFailed'));
    });

    test('consent refused keeps ads off', () async {
      final state = await AdsInit.start(
        configured: true,
        askConsent: () async => false,
        initialize: () async {},
      );
      expect(state, AdsState.consentDenied);
      expect(AdsInit.adsReady.value, isFalse);
    });

    test(
      'a consent call that throws and holds no stored consent keeps ads off',
      () async {
        final state = await AdsInit.start(
          configured: true,
          askConsent: () async => throw StateError('no network'),
          canRequestAds: () async => false,
          initialize: () async {},
        );
        expect(state, AdsState.consentDenied);
        expect(AdsInit.error, contains('no network'));
        expect(AdsInit.adsReady.value, isFalse);
      },
    );

    test(
      'a consent update that errors still serves when the SDK holds consent',
      () async {
        var initialised = false;
        final state = await AdsInit.start(
          configured: true,
          askConsent: () async => throw StateError('consent 3: timeout'),
          canRequestAds: () async => true,
          initialize: () async {
            initialised = true;
          },
        );
        expect(
          state,
          AdsState.ready,
          reason:
              'Google says to check canRequestAds() when consent gathering '
              'errors, not to assume no consent',
        );
        expect(initialised, isTrue);
        expect(AdsInit.adsReady.value, isTrue);
        expect(AdsInit.error, contains('consent 3'));
      },
    );

    test('banner sits above the bottom navigation bar, never under it', () {
      final app = File('lib/app.dart').readAsStringSync();
      final banner = app.indexOf('const BannerAdBar()');
      final nav = app.indexOf('NavigationBar(');
      expect(banner, greaterThan(0), reason: 'banner is placed in the shell');
      expect(
        banner,
        lessThan(nav),
        reason:
            'banner must come before (above) the NavigationBar in '
            'the bottomNavigationBar column',
      );
      expect(app.contains('bottomNavigationBar: Column('), isTrue);
    });

    test('interstitial and app-open are shown, not just wired', () {
      final fs = File('lib/core/ads/fullscreen_ads.dart').readAsStringSync();
      expect(fs, contains('InterstitialAd.load'));
      expect(fs, contains('AppOpenAd.load'));
      expect(fs, contains('AdConfig.interstitialUnitId'));
      expect(fs, contains('AdConfig.appOpenUnitId'));
      final results = File('lib/features/quiz/results_page.dart')
          .readAsStringSync();
      expect(
        results,
        contains('maybeShowInterstitial'),
        reason: 'interstitial needs a natural-break trigger',
      );
      final main = File('lib/main.dart').readAsStringSync();
      expect(main, contains('FullScreenAds.start()'));
    });

    test('telegram apk filename identifies app and version', () {
      final wf = File('.github/workflows/android_release.yml')
          .readAsStringSync();
      expect(wf, contains('SEND_PATH='));
      expect(wf, contains('-v\${{ github.event.inputs.version_name }}'));
    });

    test('consent then a successful initialize turns ads on', () async {
      final state = await AdsInit.start(
        configured: true,
        askConsent: () async => true,
        initialize: () async {},
      );
      expect(state, AdsState.ready);
      expect(AdsInit.adsReady.value, isTrue);
      expect(AdsInit.logLine, 'AdsInit: ready');
    });
  });
}
