/// Central app configuration. All app-wide values flow through here;
/// nothing is hardcoded in widgets.
class AppConfig {
  AppConfig._();

  // Identity
  static const String packageName = 'com.roidnet.securityplusprep';
  static const String packageSuffix = 'securityplusprep';
  static const String appName = 'Security+ Prep';
  static const String storeTitle = 'Security+ Exam Prep 2027';
  static const String developerName = 'RoidNet';

  // Monetization: free tier + Pro (RevenueCat) + AdMob.
  /// Free tier: 35% of every domain, capped at 100 questions per domain
  /// (the first ones in bank order, so the free set is deterministic).
  /// With the shipped bank every domain is over the cap, so free is
  /// 100 x 5 = 500 of 2,328 questions. A rewarded ad unlocks 10 more
  /// questions in one domain, stackable up to the domain size.
  /// Fail-closed: with no RevenueCat key, a configure failure or no
  /// network, paid content stays locked and the free tier stays open;
  /// a cached Pro entitlement still unlocks everything.
  static const double freeFractionPerDomain = 0.35;
  static const int freeCapPerDomain = 100;
  static const int rewardedUnlockCount = 10;

  /// Free tier: full mock exams per day, drawn from the free pool.
  /// Challenge and diagnostic are Pro modes and never consume this.
  static const int freeMocksPerDay = 1;
  /// On. The real AdMob ids are committed in lib/core/ads/ad_config.dart, so
  /// there is no test-id fallback left for a build to hide behind.
  static const bool adsEnabled = true;
  static const bool iapEnabled = true;

  // Links (all external links carry UTM tracking).
  static const String website =
      'https://roidnet.com/?utm_source=$packageSuffix';
  static const String whatsapp =
      'https://wa.me/905510185488?utm_source=$packageSuffix';
  static const String playStoreUrl =
      'https://play.google.com/store/apps/details?id=$packageName&utm_source=$packageSuffix';

  // Exam rules
  static const double passScore = 0.83; // 750/900 scaled, like the real SY0-801
  static const int examTimePerQuestionSec = 60;

  /// The published shape of the real paper: a maximum of 90 questions in 90
  /// minutes, a mix of multiple-choice and performance-based questions
  /// (comptia.org/en-us/certifications/security/v8/). The short mocks stay for
  /// daily practice; this one is the paper a student has to sit before the
  /// exam, so it carries the real length and the real clock.
  static const int fullMockQuestionCount = 90;
  static const int fullMockDurationSec = 90 * 60;

  /// Debug-only clock override, set from the seeded preferences so an emulator
  /// run can prove the countdown and the auto-submit without sitting ninety
  /// minutes. Always null in a release build: the guard is kDebugMode at the
  /// only place it is read, and the release paper keeps the real clock.
  static int? debugExamClockSec;

  /// Domain share of the paper, in manifest order: 16/24/19/27/14.
  static const List<double> domainWeights = [0.16, 0.24, 0.19, 0.27, 0.14];

  /// The challenge badge rule, stated in the tile's copy in three languages:
  /// a challenge run at this score, this many times.
  static const int badgeScorePct = 90;
  static const int badgeRuns = 2;

  // Smart practice sizes. Each tile names its number in three languages, so the
  // count lives here and a test keeps those sentences honest: change a size and
  // the sentence that quotes it has to change with it.
  static const int randomMixCount = 20;
  static const int challengeCount = 20;
  static const int diagnosticCount = 30;
  static const int pbqDrillCount = 10;
  static const int hardestCount = 20;

  // Daily goal options (questions/day)
  static const List<int> dailyGoalOptions = [10, 20, 30];
  static const int defaultDailyGoal = 20;

  // Standard RoidNet settings/contact config (skills: roidnet-standards)
  static const bool isReligiousApp = false;
  static const String feedbackCollection = 'feedback';
  static String get privacyPolicyUrl =>
      'https://roidnet.com/links/app-privacy.html?utm_source=$packageSuffix';
  static String get termsOfUseUrl =>
      'https://roidnet.com/links/app-terms.html?utm_source=$packageSuffix';
  static String get iqraUrl =>
      'https://roidnet.com/links/iqra.html?utm_source=$packageSuffix';
  static String get ourAppsUrl =>
      'https://roidnet.com/links/apps.html?utm_source=$packageSuffix';
  static String get whatsappChannelUrl =>
      'https://roidnet.com/l/wa-channel/?utm_source=$packageSuffix';
  static const String roidnetUrl = 'https://roidnet.com/';
  static const String supportEmail = 'info@roidnet.com';

  /// Official CompTIA SY0-801 exam objectives, the reference every question
  /// tag points at. Tapping a source line opens it.
  static const String objectivesUrl =
      'https://assets.ctfassets.net/82ripq7fjls2/6TYWUym0Nudqa8nGEnegjG/'
      'efe4d00ab0b7980a594b83edf67db802/'
      'CompTIA_Security__SY0-801_Exam_Objectives__2.0_.pdf';
  static const String whatsappNumber = '+905510185488';
  static const String contactPhone = '+905510185488';
  static String getWhatsappUrl(String languageCode) {
    final isArabic = languageCode == 'ar';
    final waName = appName;
    final message = isArabic
        ? 'السلام عليكم، أنا قادم من تطبيق ($waName) وأرغب في الاستفسار عن خدمات تطوير التطبيقات مخصصة.'
        : 'Hello, I am coming from ($waName) app and I want to inquire about custom app development services.';
    return 'https://wa.me/${whatsappNumber.replaceAll('+', '').replaceAll(' ', '')}?text=${Uri.encodeComponent(message)}';
  }
}
