# App Store Connect owner steps (no API) — securityplusprep

App: Security+ SY0-801 Exam Prep (Apple ID 6847134881, bundle com.roidnet.securityplusprep).
Everything else is done via API/CI. These console-only items block the final
Apple submit (409 APP_DATA_USAGES_REQUIRED + compliance forms, fleet pattern):

1. App Store Connect > Apps > Security+ SY0-801 Exam Prep > App Privacy:
   enter the answers below, Save, then Publish.
2. Complete the two compliance forms Apple shows for the version
   (SECURITYASF395E + AIGENERATEFD1DE in the fleet): answer truthfully —
   no regulated medical device, no generative-AI content service; the app is
   offline study questions with ads (AdMob) and subscriptions (RevenueCat).
3. Tell Muse; then run asc_submit.yml mode=submit (one combined submission:
   version 1.0 + 6 products + subscription group, MANUAL release).

## App Privacy answers (copy-ready, matches PrivacyInfo.xcprivacy + ATT)

Data used to track you (3):
- Device ID | Purposes: Third-Party Advertising | Linked to you: No | Tracking: Yes
- Advertising Data | Purposes: Third-Party Advertising | Linked to you: No | Tracking: Yes
- Product Interaction | Purposes: Third-Party Advertising + Analytics | Linked to you: No | Tracking: Yes

Data linked to you: None (no account, no login).

Data not linked to you (6):
- Coarse Location | Third-Party Advertising + Analytics | Linked: No | Tracking: No
- Performance Data | Third-Party Advertising + Analytics | Linked: No | Tracking: No
- Crash Data | Analytics + App Functionality | Linked: No | Tracking: No
- Other Diagnostic Data | Third-Party Advertising + Analytics + App Functionality | Linked: No | Tracking: No
- User ID | App Functionality | Linked: No | Tracking: No
- Purchase History | App Functionality | Linked: No | Tracking: No

Tracking: the app asks App Tracking Transparency permission before ads;
personalised ads only if the user allows it, otherwise non-personalised.

## Google Play console (if asked)

- Data Safety: answers in docs/store/data-safety.md + dashboard CSV download.
- Category: Education. Tags: Test preparation, Study guide, Education,
  Privacy & security, Science education, Job seeking.
- Ads: Yes. In-app purchases: Yes. Target audience: 18+.
- AdMob UMP consent form: create/publish in AdMob console if not done
  (ads still serve meanwhile).
