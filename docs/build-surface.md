# What the Android build declares, and what the ads need

Written for the Data Safety answer and for whoever turns ads on later. Read the
"Measured here" and "Not measured here" sections before quoting anything.

## Ads: the surface as the code has it

- Banner only. `lib/core/ads/banner_ad_bar.dart` loads one anchored adaptive
  banner and is mounted as the bottom bar of the home and practice pages.
- `lib/core/ads/ad_config.dart` reads the unit ids from dart-defines
  `ADMOB_BANNER_ANDROID` and `ADMOB_BANNER_IOS`, and falls back to Google's
  public test banner units (`ca-app-pub-3940256099942544/6300978111` and
  `.../2934735716`).
- `android/app/build.gradle.kts` fills the manifest placeholder `admobAppId`
  from the environment variable `ADMOB_APP_ID_ANDROID`, falling back to
  Google's test publisher ID `ca-app-pub-3940256099942544~3347511713`.
- `ios/Runner/Info.plist` sets `GADApplicationIdentifier` to `$(ADMOB_APP_ID)`,
  a build setting that has to be defined in Xcode or CI; it is not in the repo.
- `AppConfig.adsEnabled` in `lib/core/config/app_config.dart` is `false`. While
  it is false, `main.dart` never starts the consent flow or `MobileAds`, and the
  banner returns before it requests anything, so real ids alone change nothing.

So ads serve once four values exist and one flag is flipped: the Android AdMob
app id, the iOS AdMob app id, one banner unit per platform, and
`adsEnabled = true`.

## The release gate

`requireAdmobAppIdForRelease` fails `assembleRelease` and `bundleRelease` when
`ADMOB_APP_ID_ANDROID` is missing, empty, or still Google's test publisher ID.
Debug builds keep the test id, because that is what a debug build should show.

## Measured here

- The gate in the sibling app, awscloudpractitioner, was run three ways on the
  same box: unset fails, Google's test id fails, a real-shaped id passes.
- The ad ids and the flag above are read from the source files named beside
  them.

## Not measured here

- No merged manifest for this app. `:app:processReleaseManifest` could not run
  on the 2GB build box: the kernel OOM killer takes the Gradle daemon, at
  heaps from 600m to 800m, single worker, in-process Kotlin. The permission and
  component list in the Data Safety answer must therefore be read from a CI
  build's merged manifest or from an APK, not from this file.
- The same reason rules out an APK and a class-level SDK list for this app.
- Whether an AdMob app and banner units exist for `com.roidnet.securityplusprep`
  is an AdMob console fact, not a repo fact.
