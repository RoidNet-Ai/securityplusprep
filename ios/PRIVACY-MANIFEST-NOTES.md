# Why this manifest declares tracking while the app does not advertise

`ios/Runner/PrivacyInfo.xcprivacy` declares Device ID, Advertising Data and Product
Interaction as tracking, with three tracking domains. That is correct for the app as
designed, and it is deliberately ahead of the current code.

`lib/core/config/app_config.dart` sets `adsEnabled = false` while the real AdMob unit IDs
are missing. With ads off, the Google Mobile Ads SDK is linked but never initialised, so
nothing is collected at runtime and the App Privacy answer given to Apple is "no tracking".

Do not delete the tracking declaration to make the manifest agree with a temporary flag.
The owner has decided ads stay in this app; when the real IDs arrive, `adsEnabled` flips
and the build then matches the manifest exactly. Stripping the declaration would make the
two agree today and make the shipped build wrong tomorrow.

If ads are ever removed from this app permanently, change `adsEnabled`, the AdMob
dependency and this manifest in the same commit, and update the App Privacy answers.
