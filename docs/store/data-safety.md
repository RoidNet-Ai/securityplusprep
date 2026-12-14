# Play Data Safety answers, and the rule that keeps them true

ACTIVE: ads-on

`test/store_answers_match_code_test.dart` fails if `AppConfig.adsEnabled` in
`lib/core/config/app_config.dart` does not match the ACTIVE line above. Flipping
ads is therefore two edits in one commit: the flag, and this line plus the
answers under it. A comment in a file is not a check; this is.

Ads are on at this head: `adsEnabled` is true, the SDK is initialised in
`main()` behind Google's UMP consent form, and a banner is live. The set to
enter in the console is **Answers with ads on**. The ads-off set is kept below
only so a future flip back has something to point at; it is not the answer set
today and must not be copied into the form.

## Answers with ads on (IN FORCE NOW)

Data collected or shared:

- Advertising ID. Collected: yes. Shared: yes, with Google (AdMob) as an
  advertising partner. Purpose: Advertising or marketing. Optional: yes, where
  consent is required; the UMP consent form runs before the SDK starts.
- Financial info > Purchase history. Collected: yes. Shared: no. Purpose: App
  functionality. Optional: no.
  The app sells one subscription through RevenueCat with four products
  (`pro_weekly`, `pro_monthly`, `pro_yearly`, `pro_lifetime`). A build without
  the RevenueCat key shows no paywall and sells nothing.
- Device or other IDs > Device or other IDs. Collected: yes. Shared: no.
  Purpose: App functionality. Optional: no.
  An anonymous app user ID that RevenueCat creates so a purchase can be
  restored on another device. It is not an advertising ID.

Everything else:

- Location, Personal info, Messages, Photos and videos, Audio, Files and docs,
  Calendar, Contacts, Health, Web browsing, App activity, App info and
  performance (crash logs, diagnostics), In-app search history: NOT collected.

Security practices:

- Data is encrypted in transit: yes (billing and ad traffic use HTTPS).
- Users can request that data be deleted: yes. The purchase record itself is
  held by Google Play under its own policy; the app's own data can be removed by
  clearing it on the device, and info@roidnet.com answers deletion requests.
- Data collection is optional beyond what the app needs: the app works offline
  and needs no account; only a purchase and an ad request send anything.

Apple's App Privacy, same state:

- Identifiers > Device ID: collected, used for Third-Party Advertising.
- Identifiers > User ID: collected, App Functionality (the RevenueCat app user ID).
- Purchases > Purchase History: collected, App Functionality.
- Tracking: no. `ios/Runner/Info.plist` still carries
  `NSUserTrackingUsageDescription`, but nothing in the app requests tracking
  authorisation, so the advertising identifier is never used to track the user
  across apps. If a request is ever added, this answer changes to yes.

## Answers with ads off (NOT in force; only after the flag flips)

Same as above, except:

- Advertising ID: NOT collected. No advertising or marketing purpose declared.
- Under Apple's App Privacy, the flip removes Identifiers > Device ID for
  Third-Party Advertising. Tracking is already no, so it does not change.
- The ads library stays linked and the permissions stay in the merged manifest;
  the SDK is simply never initialised, so no ad request is made.

## Permission by permission, and why it is declared

| Permission | What uses it | Leaves the device |
| --- | --- | --- |
| com.android.vending.BILLING | RevenueCat and Play Billing for the subscription | Yes: purchase with Google, identifier with RevenueCat |
| INTERNET | Billing, ads, and opening external links in the browser | Yes, for those |
| ACCESS_NETWORK_STATE | Billing and ads libraries checking connectivity | No |
| AD_ID, ACCESS_ADSERVICES_AD_ID / _ATTRIBUTION / _TOPICS | Play Services Ads, live in this app because `adsEnabled` is true | The advertising ID |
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
