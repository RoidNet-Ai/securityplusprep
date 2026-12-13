# Play Data Safety answers, and the rule that keeps them true

ACTIVE: ads-off

`test/store_answers_match_code_test.dart` fails if `AppConfig.adsEnabled` in
`lib/core/config/app_config.dart` does not match the ACTIVE line above. Flipping
ads on is therefore two edits in one commit: the flag, and this line plus the
answers under it. A comment in a file is not a check; this is.

Everything below was read from the merged release manifest in the CI artifact
`securityplusprep-release-manifest` and from the source, not from pubspec.
Declarations follow what the app does, not what the manifest can do.

## Answers with ads off (the current state)

Data collected or shared:

- Financial info > Purchase history. Collected: yes. Shared: no. Purpose: App
  functionality. Optional: no. Processed ephemerally: no.
  The app sells one subscription through RevenueCat with four products.
- Device or other IDs > Device or other IDs. Collected: yes. Shared: no.
  Purpose: App functionality. Optional: no.
  An anonymous app user ID that RevenueCat creates so a purchase can be
  restored on another device. It is not an advertising ID.

Everything else:

- Location, Personal info, Messages, Photos and videos, Audio, Files and docs,
  Calendar, Contacts, Health, Web browsing, App activity, App info and
  performance (crash logs, diagnostics), In-app search history: NOT collected.
- Advertising ID: NOT collected. No advertising or marketing purpose is
  declared. The ads library is linked and the permission is in the manifest, but
  `adsEnabled` is false, so the SDK is never initialised and no ad request is
  made.

Security practices:

- Data is encrypted in transit: yes (the billing traffic uses HTTPS).
- Users can request that data be deleted: yes, in-app the subscription and its
  identifiers can be removed by contacting the address in the listing; the
  purchase record itself is held by Google Play under its own policy.
- Data collection is optional beyond what the app needs: the app works offline
  and no account is required; only a purchase sends anything.

## Answers with ads on (use these only after the flag flips)

Same as above, except:

- Advertising ID. Collected: yes. Shared: yes, with Google (AdMob) as an
  advertising partner. Purpose: Advertising or marketing. Optional: yes, where
  consent is required.
- Device or other IDs: unchanged.
- Under Apple's App Privacy, the same flip adds Identifiers > Device ID for
  Third-Party Advertising, and Tracking: yes, which is what the app's existing
  App Tracking Transparency prompt is for. While ads are off, Tracking is no.

## Permission by permission, and why it is declared

| Permission | What uses it | Leaves the device |
| --- | --- | --- |
| com.android.vending.BILLING | RevenueCat and Play Billing for the subscription | Yes: purchase with Google, identifier with RevenueCat |
| INTERNET | Billing, and opening external links in the browser | Yes, only for those |
| ACCESS_NETWORK_STATE | Billing and ads libraries checking connectivity | No |
| AD_ID, ACCESS_ADSERVICES_AD_ID / _ATTRIBUTION / _TOPICS | Play Services Ads, linked but never initialised while `adsEnabled` is false | No while off; advertising ID when on |
| POST_NOTIFICATIONS, RECEIVE_BOOT_COMPLETED, WAKE_LOCK, FOREGROUND_SERVICE | Local study reminders scheduled on the device | No |
| VIBRATE | Haptics | No |
| DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION | androidx.core internal, carried by every recent Flutter app | No |

## Not collected, and the reason it is worth saying

No crash reporting SDK is linked: no Crashlytics, Sentry, Bugsnag or Datadog in
the merged manifest or the resolved release classpath. No analytics SDK either.
No location, camera, microphone, contacts, SMS, call log or storage permission
is declared, and no `uses-feature` entry exists.

## What this document does not prove

It is a reading of the manifest and the source. No network capture has been made
on a device, and no device run of this app exists yet.
