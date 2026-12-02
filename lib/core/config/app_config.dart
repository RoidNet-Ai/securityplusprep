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

  // Monetization: AdMob banner on Home and Practice.
  /// Free tier: full mock exams per day. Applies only when billing is
  /// configured (RevenueCat keys passed at build time).
  static const int freeMocksPerDay = 1;
  static const bool adsEnabled = false; // off until real AdMob unit IDs land (release builds fall back to Google test IDs)
  static const bool iapEnabled = true;

  // Links (all external links carry UTM tracking).
  static const String website =
      'https://roidnet.com/?utm_source=$packageSuffix';
  static const String whatsapp =
      'https://wa.me/905417121571?utm_source=$packageSuffix';
  static const String playStoreUrl =
      'https://play.google.com/store/apps/details?id=$packageName&utm_source=$packageSuffix';

  // Exam rules
  static const double passScore = 0.83; // 750/900 scaled, like the real SY0-801
  static const int examTimePerQuestionSec = 60;

  // Daily goal options (questions/day)
  static const List<int> dailyGoalOptions = [10, 20, 30];
  static const int defaultDailyGoal = 20;
}
