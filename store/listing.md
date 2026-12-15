# Security+ Prep: listing copy, and where every field lives

Written 14 Dec 2026. The copy itself lives in `fastlane/metadata/`, one file per field, and that is the only copy in this repo. This sheet maps each field to its file and records the console answers. If a value here disagrees with a file under `fastlane/metadata/`, the file is right and this sheet is stale.

Default language on both stores: English (United States). Arabic is an additional language with a full listing of its own, not a translation stub.

## Google Play

| Field | Value | Characters |
| --- | --- | --- |
| App name, en-US (limit 30) | `CompTIA Security+ Prep SY0-801` | 30 / 30 |
| Short description, en-US (limit 80) | `CompTIA Security+ prep: practice by domain, take a mock exam, review mistakes.` | 78 / 80 |
| Full description, en-US (limit 4,000) | `fastlane/metadata/android/en-US/full_description.txt` | 3791 / 4,000 |
| App name, ar (limit 30) | `تحضير اختبار أمن المعلومات` | 26 / 30 |
| Short description, ar (limit 80) | `تحضير اختبار أمن المعلومات: تدرب حسب المجال وراجع أخطاءك مع الشرح.` | 66 / 80 |
| Full description, ar (limit 4,000) | `fastlane/metadata/android/ar/full_description.txt` | 2968 / 4,000 |
| App name, es-US (limit 30) | `Security+ Prep` | 14 / 30 |
| Short description, es-US (limit 80) | `Tests de práctica CompTIA Security+ SY0-801 con explicaciones.` | 62 / 80 |
| Full description, es-US (limit 4,000) | `fastlane/metadata/android/es-US/full_description.txt` | 1053 / 4,000 |
| Category | Education |  |
| Contains ads | yes. Every ad answer on both stores is the ads-on set (see `docs/store/store-forms.md`) |  |
| In-app purchases | **yes**. One subscription through RevenueCat with four products (`pro_weekly`, `pro_monthly`, `pro_yearly`, `pro_lifetime`). A build without the RevenueCat key shows no paywall and sells nothing. |  |
| Privacy policy | https://roidnet-ai.github.io/roidnet-dashboard/legal/app-privacy.html |  |
| Terms of use | https://roidnet-ai.github.io/roidnet-dashboard/legal/app-terms.html |  |
| Support email | info@roidnet.com |  |

## App Store

| Field | en-US | ar-SA | es-MX |
| --- | --- | --- | --- |
| Name | `Security+ Prep` (14 / 30) | `تحضير Security+‎` (16 / 30) | `Security+ Prep` (14 / 30) |
| Subtitle | `SY0-801 practice exams` (22 / 30) | `اختبارات SY0-801 التدريبية` (26 / 30) | `Exámenes SY0-801` (16 / 30) |
| Keywords | `security+,sy0-801,comptia,certification,cybersecurity,mock exam,practice test,it` (80 / 100) | `security+,اختبار,سايبر,شبكات,تدريب` (34 / 100) | `security+,sy0-801,comptia,certificacion,ciberseguridad,examen,estudio` (69 / 100) |
| Description | `description.txt` (869 / 4,000) | `description.txt` (809 / 4,000) | `description.txt` (1053 / 4,000) |

| App Store record | Value |
| --- | --- |
| Category | Education |
| Age rating | 4+ |
| Privacy policy URL | https://roidnet-ai.github.io/roidnet-dashboard/legal/app-privacy.html |
| Support URL | https://roidnet.com/ |
| Default language | English (United States) |

## Contact in the listing

- Privacy policy: https://roidnet-ai.github.io/roidnet-dashboard/legal/app-privacy.html (English and Arabic on one page, written for these ten apps).
- Terms of use: https://roidnet-ai.github.io/roidnet-dashboard/legal/app-terms.html (English and Arabic, same page pair).
- Support email: info@roidnet.com, the address the app itself shows in Settings.
- Support URL for the App Store record: https://roidnet.com/ (the company site, which carries the contact address).
- No phone number goes in any listing field. The app shows +963 933 025 098 in Settings; the listing still does not print it, because the stores take a support email and not a number.

## Claims in this copy, and where each was checked

| Claim | Checked against |
| --- | --- |
| 2,328 questions | `assets/questions/*.json`, five section files (d1 422, d2 548, d3 459, d4 562, d5 337); `test/copy_consistency_test.dart` recomputes it from the bank on every run |
| five sections | the five category files the app shows (each has more than 10 questions) |
| SY0-801 only | the app carries Security+ SY0-801 and no other exam code |
| works offline | the study bank ships in the app; nothing but the ad request and billing goes to the network |

## Language

The UI is in English, Spanish and Arabic. Questions and choices are in English. Most explanations also have an Arabic version, with English fallback.

## Ads

The app carries a live Google AdMob banner. The app id and the banner unit are in `lib/core/ads/ad_config.dart`, and the SDK starts on launch behind Google's UMP consent form. The Play "contains ads" answer and every data-safety and App Privacy answer about the advertising identifier are the ads-on set, recorded in `docs/store/store-forms.md`.
