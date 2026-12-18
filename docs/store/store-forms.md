# Store record: Security+ Prep

Written 14 Dec 2026. This is the answer sheet for Play Console and App Store Connect. Nothing here is uploaded automatically, and the listing copy is in `fastlane/metadata/`.

## Category

- Google Play: **Education**
- App Store: **Education** (primary). No secondary category.

## Links the listing carries

- Privacy policy URL: https://roidnet.com/links/app-privacy.html
- Terms of use URL: https://roidnet.com/links/app-terms.html
- Both are the RoidNet policy pages, English and Arabic on one page, written for these ten apps. The older pages on roidnet.com are no longer linked from anything here.

## Ads and purchases

- Contains ads: **yes**. The app id and banner unit are in `lib/core/ads/ad_config.dart`, and the SDK starts on launch behind Google's UMP consent form.
- In-app purchases: **yes**. One subscription through RevenueCat with six products (`pro_weekly` $7.99, `pro_monthly` $14.99, `pro_yearly` $59.99, `pro_lifetime` $89.99, plus welcome discount `pro_yearly_discount` $44.99 and `pro_lifetime_discount` $64.99 shown when the first paywall closes). A build without the RevenueCat key shows no paywall and sells nothing.
- Every answer below about the advertising identifier is the ads-on set. This app has no ads-off state.

## Google Play content rating (IARC questionnaire)

Every content question is "No". The app ships no user-generated content, no user-to-user interaction, no third-party web browsing, no violence, no sexual content, no profanity, no drugs and no gambling.

| Question | Answer |
| --- | --- |
| Violence (cartoon, realistic, blood) | No |
| Sexuality, nudity, suggestive content | No |
| Profanity or crude humour | No |
| Controlled substances (drugs, alcohol, tobacco) | No |
| Gambling (real or simulated) | No |
| User-generated content, or users interacting | No |
| Shares the user's location | No |
| Shares personal information | No |
| Digital purchases | Yes |
| Contains ads | Yes |

## App Store age rating

The app rates **4+**.

| Question | Answer |
| --- | --- |
| Cartoon or fantasy violence | None |
| Realistic violence | None |
| Prolonged graphic or sadistic realistic violence | None |
| Profanity or crude humour | None |
| Mature or suggestive themes | None |
| Horror or fear themes | None |
| Medical or treatment information | None |
| Alcohol, tobacco or drug use | None |
| Simulated gambling | None |
| Sexual content or nudity | None |
| Graphic sexual content and nudity | None |
| Gambling and contests | None |
| Unrestricted web access | None |
| User-generated content | None |

## Data safety (Play) and App Privacy (Apple)

The full answer set, permission by permission, is in `docs/store/data-safety.md`. Read that file, not this summary, when filling the form. In short:

- Advertising ID: collected **yes**, shared **yes** with Google (AdMob), purpose advertising or marketing, optional yes where consent is required (the app runs Google's UMP consent form before the SDK starts).
- Purchase history: collected **yes**, shared no, purpose app functionality.
- Device or other IDs: collected **yes**, shared no, purpose app functionality (the anonymous RevenueCat app user id, so a purchase can be restored on another device).
- Everything else: not collected. No location, personal info, messages, photos or videos, audio, files, calendar, contacts, health, web browsing, app activity, crash logs or in-app search history.
- Data is encrypted in transit: **yes**.
- Users can request deletion: **yes**, by writing to info@roidnet.com; the app's own data can be cleared on the device.

Apple's App Privacy, same state:

- Identifiers > Device ID: collected, used for **third-party advertising**.
- Identifiers > User ID: collected, app functionality.
- Purchases > Purchase history: collected, app functionality.
- **Tracking: yes.** The app requests App Tracking Transparency authorisation before ads (`lib/core/ads/ads_init.dart`); personalised ads only when authorised, otherwise non-personalised. `PrivacyInfo.xcprivacy` declares NSPrivacyTracking=true with Device ID, Advertising Data and Product Interaction used for third-party advertising (not linked). Dashboard App Privacy answers match this manifest (verified 2026-12-16).

## What this document does not prove

It is a reading of the source, the manifests and the app's own data on 14 Dec 2026. No network capture has been made on a device, and the Data safety form itself is filled by hand.

## Apple SKU note (2026-12-18)

The App Store Connect app SKU for this app is `budgetplanner` (set wrongly at
creation; app id 6847134881, bundle `com.roidnet.securityplusprep`).
Apple does not allow changing it: PATCH /v1/apps/{id} with `sku` returns
409 ENTITY_ERROR.ATTRIBUTE.NOT_ALLOWED ("The attribute 'sku' can not be
included in a 'UPDATE' operation", verified live 2026-12-18, run 50333782238).
The SKU is an internal App Store Connect identifier only; it is not shown to
users, does not affect the bundle id, products, RevenueCat linkage or review.
Do not create a new app to fix it. New apps must set SKU = package suffix.
