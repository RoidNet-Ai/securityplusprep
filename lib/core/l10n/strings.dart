import 'package:material_ui/material_ui.dart';

import 'digits.dart';

/// String table. All user-facing text goes through here so a locale
/// (e.g. Spanish) can be added later by adding one more map.
class Strings {
  Strings(this.code);
  final String code;

  /// Exposed for tests that audit locale coverage.
  static Map<String, Map<String, String>> get debugTable => _table;

  static Strings of(BuildContext context) =>
      Strings(Localizations.localeOf(context).languageCode);

  String t(String key, [Map<String, String> args = const {}]) {
    var value = (_table[code] ?? _table['en']!)[key] ?? _table['en']![key] ?? key;
    args.forEach((k, v) => value = value.replaceAll('{$k}', v));
    // Every numeral a user reads in Arabic is Arabic-Indic (fleet rule).
    return localizeDigits(value, code);
  }

  static const Map<String, Map<String, String>> _table = {
    'en': {
      'appName': 'Security+ Prep',
      'tabHome': 'Home',
      'tabPractice': 'Practice',
      'tabExam': 'Exam',
      'tabReview': 'Review',
      'tabStats': 'Stats',
      'tabSettings': 'Settings',
      'pressBackAgain': 'Press back again to exit',

      // Onboarding
      'onboardingTitle': 'What are you preparing for?',
      'onboardingSubtitle':
          'Pick your exam track and focus areas. We will order your study plan around them.',
      'onboardingEndorsements': 'Focus areas',
      'onboardingDone': 'Build my plan',

      // Home
      'homeGreeting': 'Ready to practise for Security+?',
      'homeStepPick': 'Pick a domain to drill',
      'homeDrill': 'Drill this domain',
      'homeStartHere': 'Start here',
      'homeColDomain': 'Domain',
      'homeColMastery': 'Mastery',
      'glossaryTitle': 'Acronym glossary',
      'glossarySearch': 'Search an acronym',
      'glossaryEmpty': 'Nothing matches that acronym yet.',
      'glossaryAction': 'Spell it out',
      'reportQuestion': 'Report a problem',
      'openFailed': 'Could not open the link',
      'homeMore': 'More practice',
      'homeReadiness': 'Readiness',
      'homeOfBank': '{done} of {total} questions answered',
      'homeContinue': 'Continue',
      'homeDailyGoal': 'Daily goal',
      'homeDailyProgress': '{done} / {goal} today',
      'homeStreak': '{n}-day streak',
      'homeCategories': 'Study by category',
      'homeQuickExam': 'Exam simulator',
      'weakestTitle': 'Weakest area',
      'weakestAccuracy': '{pct}% accuracy',
      'homeQuickMissed': 'Missed questions',
      'homeQuickDaily': 'Question of the day',
      'bookmarkAdd': 'Bookmark this question',
      'bookmarkRemove': 'Remove bookmark',
      'readAloud': 'Read aloud (Pro)',
      'smartChallenge': 'Challenge',
      'smartChallengeSub': '20 timed questions from your weak spots',
      'smartChallengeBadge': 'Challenge badge earned: 90%+ twice',
      'practiceTileSub': '{n} questions  ·  {a}/{n} done  ·  {m} missed',
      'doneN': '{n} done',
      'reminderSetting': 'Daily study reminder',
      'reminderOff': 'Off',
      'reminderAt': 'Every day at {t}',
      'reminderTitle': 'Time to study',
      'reminderBody': 'A few practice questions today keep your streak going.',
      'reminderDenied': 'Notifications are blocked. Allow them in system settings to use reminders.',
      'homeQuickBookmarks': 'Bookmarks',
      'homeQuickSearch': 'Search',
      'comingSoon': 'Coming soon',
      'sampleTag': 'Sample',
      'questionsCount': '{q}',

      // Practice
      'practiceTitle': 'Practice',
      'smartModes': 'Quick modes',
      'smartRandom': 'Random 20',
      'smartRandomSub': 'Mixed questions from every category',
      'smartPbq': 'Performance-based',
      'smartPbqSub': 'Order the steps and match the terms, as the exam asks',
      'smartHard': 'Hard questions',
      'smartHardSub': 'Questions you get wrong most often',
      'smartSaved': 'Saved questions',
      'smartSavedSub': 'Your bookmarks',
      'smartDiagnostic': 'Diagnostic test',
      'smartDiagnosticSub': '30 mixed questions, timed, no feedback until the end',
      'smartEmpty': 'Nothing here yet. Answer some questions first.',
      'homePassChance': 'Practice progress estimate',
      // Unused: no widget reads this key today. Kept rather than deleted, and
      // marked here so the next reader does not treat it as live copy.
      'homePassChanceNeed': 'Answer 20 questions to see the estimate',
      'homePassChanceNote': 'Based on your accuracy and how much of the bank you covered. An estimate, not a prediction.',
      'practiceStart': 'Start practice',
      'practiceAll': 'All questions',
      'practiceUnseen': 'Unseen only',
      'practiceMissed': 'Previously missed',

      // Quiz
      'questionOf': 'Question {current} of {total}',
      'checkAnswer': 'Check',
      'matchPick': 'Choose',
      'nextQuestion': 'Next',
      'finishQuiz': 'Finish',
      'correctAnswer': 'Correct',
      'wrongAnswer': 'Incorrect',
      'explanation': 'Explanation',
      'sourceLabel': 'Source',
      'bookmark': 'Bookmark',
      'bookmarked': 'Bookmarked',
      'quitQuiz': 'End session?',
      'quitQuizBody': 'Your progress in this session will be lost.',
      'keepGoing': 'Keep going',
      'endSession': 'End session',
      'timeLeft': '{time} left',

      // Exam
      'examTitle': 'Exam simulator',
      'examSubtitle':
          'Timed, no feedback until the end. Passing score: {pct}%, like the real thing.',
      'examQuestions': '{q}',
      'examMinutes': '~{q}',
      'examStart': 'Start exam',
      'examAllMixed': 'All categories mixed',
      'examFullMock': 'Full-length mock',
      'examFullMockNote':
          'The real paper is up to 90 questions in 90 minutes. This mock is that length and that clock, split across the five domains the way the exam splits them.',

      // Results
      'resultsPassed': 'You passed',
      'resultsFailed': 'Keep practicing',
      'resultsScore': '{correct} / {total} correct',
      'resultsPct': '{pct}%',
      'resultsReview': 'Review answers',
      'resultsRetryMissed': 'Retry missed',
      'resultsNewSession': 'New session',
      'resultsBackHome': 'Next: pick a domain',
      'resultsTime': 'Time used: {time}',

      // Review
      'reviewMissed': 'Missed questions',
      'reviewBookmarks': 'Bookmarked',
      'reviewEmptyMissed': 'No missed questions. Nice work.',
      'reviewEmptyBookmarks': 'No bookmarks yet. Tap the bookmark icon on any question.',
      'reviewCleared': 'Removed from missed after two correct answers in a row',

      // Search
      'searchHint': 'Search questions, ports, acronyms...',
      'searchPrompt':
          'Type at least two letters to search the whole bank.',
      'searchEmpty': 'No matches. Try another word.',

      // Stats
      'statsTitle': 'Your stats',
      'statsAnswered': 'Answered',
      'statsAccuracy': 'Accuracy',
      'statsByCategory': 'Accuracy by category',
      'statsExams': 'Exam history',
      'statsNoAnswers':
          'No answers recorded yet. One short drill fills this in.',
      'statsNoExams': 'No exams taken yet.',
      'statsPassed': 'Passed',
      'statsFailed': 'Failed',
      'statsBestCategory': 'Strongest topic',
      'statsWorstCategory': 'Needs work',

      // Settings
      'settingsTitle': 'Settings',
      'settingsTheme': 'Theme',
      'themeSystem': 'System',
      'themeLight': 'Light',
      'themeDark': 'Dark',
      'settingsDailyGoal': 'Daily goal',
      'settingsDailyGoalSub': '{n} questions per day',
      'settingsReset': 'Reset all progress',
      'settingsResetConfirm': 'This deletes every answer, streak and exam result. Sure?',
      'settingsResetYes': 'Reset everything',
      'cancel': 'Cancel',
      'settingsShare': 'Share this app',
      'settingsRate': 'Rate the app',
      'settingsAbout': 'About & disclaimer',
      'settingsPrivacy': 'Privacy',
      'settingsPrivacyBody':
          'Questions, answers and progress are stored on your phone and are not uploaded. No account is needed. Purchases are handled by the app store; we do not see your payment details.',
      'developedBy': 'Developed by RoidNet',
      'customAppPitch': 'Request a custom mobile app for your business',
      'contactWhatsapp': 'WhatsApp',
      'website': 'Website',
      'version': 'Version {v}',

      // Disclaimer
      'disclaimerTitle': 'About & disclaimer',
      'disclaimerBody':
          'Security+ Prep contains practice questions written by RoidNet and aligned to the public CompTIA Security+ V8 (SY0-801) exam objectives. They are NOT official exam questions, and no one outside CompTIA knows the exact questions on your test.\n\nExam objectives change between versions. Always confirm details with the official CompTIA exam objectives before relying on them.\n\nEvery question shows its objective reference so you can verify it yourself.\n\nSecurity+ Prep is an independent app. It is not affiliated with, sponsored by, or endorsed by CompTIA, Inc. CompTIA and Security+ are trademarks of CompTIA, Inc.',
      'disclaimerAccept': 'I understand',

      // Misc
      'ok': 'OK',
      'done': 'Done',
      'seeAll': 'See all',
      'emptyCategoryBody': 'Questions for this category are being written and will ship in an update.',

      // Billing, onboarding, languages
      'close': 'Close',
      'back': 'Back',
      'continue': 'Continue',
      'retry': 'Try again',
      'welcomeTitle': 'Get ready for the Security+ exam',
      'welcomeSub': 'Practice that follows your progress, with every answer explained and sourced.',
      'welcomeB1': 'Original questions aligned to the public CompTIA exam objectives',
      'welcomeB2': 'Timed mock exams with the real passing score',
      'welcomeB3': 'See your progress and weak topics',
      'settingsLanguage': 'Language',
      'langSystem': 'Device language',
      'translatedNote': 'The app and the explanations are translated. Questions and answer choices stay in English, like the real test.',
      'dateTitle': 'When is your test?',
      'dateSub': 'We use this to set your study pace.',
      // Unused: no widget reads this key today. Kept rather than deleted, and
      // marked here so the next reader does not treat it as live copy.
      'date_soon': 'Within 2 weeks',
      'date_month': 'Within a month',
      // Unused: no widget reads this key today. Kept rather than deleted, and
      // marked here so the next reader does not treat it as live copy.
      'date_later': 'In 1 to 3 months',
      'date_none': 'No date yet',
      'goalTitle': 'Pick a daily goal',
      'goalSub': 'A small daily habit beats a last-minute cram.',
      'goalPlan': '{n} questions a day covers all {total} questions in about {days} days.',
      'paywallTitle': 'Unlock everything for your test',
      'paywallLimitTitle': 'You used today\'s free mock exam',
      'paywallResultTitle': 'Ready for the next mock exam?',
      'paywallSub': 'Free: 100 questions in every domain and one mock exam a day. Pro unlocks every question and removes the limits.',
      'paywallB1': 'All 2,328 questions in every domain, unlimited mock exams',
      'paywallB2': 'Weak-area, challenge and diagnostic drills',
      'paywallB3': 'Supports ongoing development',
      'paywallB4': 'Read aloud for every question',
      'plansUnavailable': 'Plans could not be loaded. Check your connection and try again.',
      'perWeek': '{price} per week',
      'perMonth': '{price} per month',
      'plan_pro_weekly': 'Weekly',
      'plan_pro_monthly': 'Monthly',
      'plan_pro_yearly': 'Yearly',
      'plan_pro_lifetime': 'Lifetime',
      'planLifetimeNote': 'One payment, yours for good',
      'planRenewsWeekly': 'Renews every week until cancelled',
      'planRenewsMonthly': 'Renews every month until cancelled',
      'planRenewsYearly': 'Renews every year until cancelled',
      'planRecommended': 'Recommended',
      'ctaTrial': 'Start free trial',
      'ctaContinue': 'Continue',
      'purchaseFailed': 'The purchase did not go through. You have not been charged.',
      'restorePurchases': 'Restore purchases',
      'restoreOk': 'Purchases restored',
      'restoreNone': 'No purchases found to restore',
      'legalSub': 'Weekly, monthly and yearly plans renew automatically at the price shown until you cancel. Payment is charged to your store account. If it includes a free trial, you are charged when the trial ends unless you cancel before. The store shows the trial length and the charge date before you confirm. Manage or cancel any time in your store account settings.',
      'legalOneOff': 'One-time payment charged to your store account. It does not renew.',
      'welcomeOffer': 'Special discount offer',
      'plan_pro_yearly_discount': 'Yearly (discount)',
      'plan_pro_lifetime_discount': 'Lifetime (discount)',
      'lockedTitle': 'This is locked in the free tier',
      'lockedBody': '{free} of {total} questions in this domain are open. {locked} are locked.',
      'lockedProBody': 'This mode is part of Pro. Free keeps 100 questions in every domain and one mock exam a day.',
      'freeLockedCounts': '{free} free · {locked} locked',
      'lockedCount': '{locked} locked',
      'unlockWithPro': 'Unlock everything with Pro',
      'watchAdUnlock': 'Watch an ad, unlock {n} more in this domain',
      'adUnavailable': 'No ad is available right now. Nothing was unlocked.',
      'adRewardEarned': '{n} more questions unlocked in this domain.',
      'proModeLocked': 'Pro mode',
      'proUpgrade': 'Upgrade to Pro',
      'proActive': 'Pro is active',
      'examSuffix': 'exam',
      'suffixNew': 'new',
      'suffixMissed': 'missed',
      'cat_d1': 'General Security Concepts',
      'cat_d2': 'Threats & Attacks',
      'cat_d3': 'Security Architecture',
      'cat_d4': 'Security Operations',
      'cat_d5': 'Program Management',
      'guide_d1_title': '''General Security Concepts (16%)''',
      'guide_d1_body': '''This domain is the exam's foundation: security control types, change management and cryptographic solutions.

How to study: learn to name the control type (technical, managerial, operational, physical; preventive, detective, corrective) for any example. For crypto, know what each tool proves: hashing gives integrity, signatures give non-repudiation, certificates bind keys to identities.

Watch for: salting vs key stretching, symmetric vs asymmetric trade-offs, and why change management approvals come before deployment.''',
      'guide_d2_title': '''Threats, Vulnerabilities, and Attacks (24%)''',
      'guide_d2_body': '''The largest domain after operations: threat actors, attack vectors, indicators of malicious activity, vulnerabilities and AI risks.

How to study: for every attack name, learn one line of 'how it works' and one line of 'how you would spot it'. Phishing variants, injection attacks, credential attacks and malware types are recall-heavy; indicators (beaconing, impossible travel, odd DNS) reward pattern recognition.

Watch for: the difference between vulnerability classes (SQLi, XSS, SSRF, path traversal) and between threat actors' motivations.''',
      'guide_d3_title': '''Security Architecture (19%)''',
      'guide_d3_body': '''Design-side security: architecture models, secure infrastructure, data protection, resilience and recovery. Most port and protocol questions live here.

How to study: ports are pure memory - drill them daily in short sets. For design questions, ask what the scenario protects (confidentiality, availability, integrity) and pick the simplest control that does it.

Watch for: RAID levels, backup types and site tiers (hot/warm/cold) - they differ only in cost versus recovery speed.''',
      'guide_d4_title': '''Security Operations (27%)''',
      'guide_d4_body': '''The biggest domain: hardening, monitoring, vulnerability management, identity and access, automation, incident response and investigations.

How to study: learn the incident response order cold (preparation, detection, containment, recovery, lessons learned) and practise reading log scenarios: what fired, what it means, what to do first. IAM questions reward the least-privilege answer.

Watch for: SIEM/EDR/SOAR roles, evidence handling (order of volatility, chain of custody) and vulnerability handling order: identify, prioritize, remediate, validate.''',
      'guide_d5_title': '''Program Management and Oversight (14%)''',
      'guide_d5_body': '''The business side: governance, risk, compliance, third-party risk, audits and security awareness.

How to study: know which document does what - policies set rules, standards set requirements, procedures set steps. For risk, practise the math (SLE, ALE, ARO) until it is automatic, and learn the risk responses: accept, avoid, transfer, mitigate.

Watch for: third-party questions (vendor reviews, agreements) and privacy concepts (PII vs PHI, data owner vs custodian).''',

      'questionsEnglishNote': 'Questions and explanations are in English, as on the real exam. Only the app itself is in your language.',
      'settingsWhatsNew': '''What's new''',
      'whatsNewTitle': '''What's new''',
      'whatsNewBody': '''The bank is now organised by the five official Security+ V8 exam domains: General Security Concepts; Threats, Vulnerabilities, and Attacks; Security Architecture; Security Operations; and Security Program Management and Oversight.

New item types in practice: put incident response steps in order, and match terms to their meanings.

Every question still carries its own explanation and source reference. A short study guide for each domain is under Settings > Study guides.''',
      'settingsGuides': '''Study guides''',
      'guidesTitle': '''Study guides''',
      'guidesSub': '''A short orientation for each question area before you start drilling.''',
    },
    'ar': {
      'appName': 'تحضير سيكيوريتي بلس',
      'tabHome': 'الرئيسية',
      'tabPractice': 'التدريب',
      'tabExam': 'الاختبار',
      'tabReview': 'المراجعة',
      'tabStats': 'الإحصاءات',
      'tabSettings': 'الإعدادات',
      'pressBackAgain': 'اضغط رجوع مرة أخرى للخروج',
      'onboardingTitle': 'لماذا تستعد؟',
      'onboardingSubtitle': 'اختر مسار الاختبار ومجالات التركيز، وسنرتب خطة دراستك حولها.',
      'onboardingEndorsements': 'مجالات التركيز',
      'onboardingDone': 'أنشئ خطتي',
      'homeGreeting': 'جاهز للتدرب على اختبار سيكيوريتي بلس؟',
      'homeStepPick': 'اختر مجالًا للتدرب',
      'homeDrill': 'تدرب على هذا المجال',
      'homeStartHere': 'ابدأ من هنا',
      'homeColDomain': 'المجال',
      'homeColMastery': 'الإتقان',
      'glossaryTitle': 'قاموس الاختصارات',
      'glossarySearch': 'ابحث عن اختصار',
      'glossaryEmpty': 'لا يوجد اختصار مطابق بعد.',
      'glossaryAction': 'اعرف المعنى',
      'reportQuestion': 'أبلغ عن مشكلة',
      'openFailed': 'تعذر فتح الرابط',
      'homeMore': 'مزيد من التدريب',
      'homeReadiness': 'الجاهزية',
      // {q} is the count with its noun already inflected for Arabic (3 أسئلة,
      // 11 سؤالًا, سؤال واحد); the other languages keep their own {n} template.
      'homeOfBank': 'أجبت عن {done} من {q}',
      'homeContinue': 'متابعة',
      'homeDailyGoal': 'الهدف اليومي',
      'homeDailyProgress': '{done} / {goal} اليوم',
      'homeStreak': 'سلسلة {q}',
      'homeCategories': 'الدراسة حسب القسم',
      'homeQuickExam': 'محاكي الاختبار',
      'weakestTitle': 'أضعف مجال',
      'weakestAccuracy': 'دقة {pct}%',
      'homeQuickMissed': 'الأسئلة الخاطئة',
      'homeQuickDaily': 'سؤال اليوم',
      'bookmarkAdd': 'احفظ هذا السؤال',
      'bookmarkRemove': 'أزل الحفظ',
      'readAloud': 'قراءة بصوت عالٍ (برو)',
      'smartChallenge': 'التحدي',
      'smartChallengeSub': '20 سؤالًا بوقت محدد من نقاط ضعفك',
      'smartChallengeBadge': 'نلت شارة التحدي: 90% أو أكثر مرتين',
      'practiceTileSub': '{q}  ·  أُنجز {a}/{n}  ·  {m} خاطئة',
      'doneN': 'أُنجز {n}',
      'reminderSetting': 'تذكير الدراسة اليومي',
      'reminderOff': 'متوقف',
      'reminderAt': 'كل يوم الساعة {t}',
      'reminderTitle': 'حان وقت الدراسة',
      'reminderBody': 'بضعة أسئلة تدريبية اليوم تحافظ على سلسلة التزامك.',
      'reminderDenied': 'الإشعارات محظورة، اسمح بها من إعدادات النظام لاستخدام التذكيرات.',
      'homeQuickBookmarks': 'المحفوظة',
      'homeQuickSearch': 'بحث',
      'comingSoon': 'قريبًا',
      'sampleTag': 'عيّنة',
      'questionsCount': '{q}',
      'practiceTitle': 'التدريب',
      'smartModes': 'أوضاع سريعة',
      'smartRandom': 'عشوائي 20',
      'smartRandomSub': 'أسئلة متنوعة من كل الأقسام',
      'smartPbq': 'الأسئلة التطبيقية',
      'smartPbqSub': 'رتّب الخطوات وطابق الأزواج',
      'smartHard': 'الأسئلة الصعبة',
      'smartHardSub': 'الأسئلة التي تخطئ فيها أكثر',
      'smartSaved': 'الأسئلة المحفوظة',
      'smartSavedSub': 'إشاراتك المرجعية',
      'smartDiagnostic': 'اختبار تشخيصي',
      'smartDiagnosticSub': '30 سؤالًا متنوعًا بوقت محدد ودون عرض الإجابات حتى النهاية',
      'smartEmpty': 'لا شيء هنا بعد، أجب عن بعض الأسئلة أولًا.',
      'homePassChance': 'تقدير تقدمك في التدريب',
      'homePassChanceNeed': 'أجب عن 20 سؤالًا لترى التقدير',
      'homePassChanceNote': 'يعتمد على دقتك ومقدار ما غطيته من بنك الأسئلة، تقدير وليس توقعًا.',
      'practiceStart': 'ابدأ التدريب',
      'practiceAll': 'كل الأسئلة',
      'practiceUnseen': 'غير المعروضة فقط',
      'practiceMissed': 'التي أخطأت فيها سابقًا',
      'questionOf': 'السؤال {current} من {total}',
      'checkAnswer': 'تحقق',
      'matchPick': 'اختر',
      'nextQuestion': 'التالي',
      'finishQuiz': 'إنهاء',
      'correctAnswer': 'صحيح',
      'wrongAnswer': 'خطأ',
      'explanation': 'الشرح',
      'sourceLabel': 'المصدر',
      'bookmark': 'حفظ',
      'bookmarked': 'محفوظ',
      'quitQuiz': 'إنهاء الجلسة؟',
      'quitQuizBody': 'سيضيع تقدمك في هذه الجلسة.',
      'keepGoing': 'واصل',
      'endSession': 'إنهاء الجلسة',
      'timeLeft': 'المتبقي {time}',
      'examTitle': 'محاكي الاختبار',
      'examSubtitle': 'بوقت محدد ودون عرض الإجابات حتى النهاية، درجة النجاح: {pct}%، مثل الاختبار الحقيقي.',
      'examQuestions': '{q}',
      'examMinutes': 'نحو {q}',
      'examStart': 'ابدأ الاختبار',
      'examAllMixed': 'كل الأقسام مختلطة',
      'examFullMock': 'المحاكاة الكاملة',
      'examFullMockNote':
          'الورقة الحقيقية تصل إلى 90 سؤالًا في 90 دقيقة. هذه المحاكاة بالطول والمدة نفسيهما، موزعة على المجالات الخمسة كما يوزعها الاختبار.',
      'resultsPassed': 'لقد نجحت',
      'resultsFailed': 'واصل التدريب',
      'resultsScore': '{correct} / {total} صحيحة',
      'resultsPct': '{pct}%',
      'resultsReview': 'مراجعة الإجابات',
      'resultsRetryMissed': 'أعد الخاطئة',
      'resultsNewSession': 'جلسة جديدة',
      'resultsBackHome': 'التالي: اختر مجالًا',
      'resultsTime': 'الوقت المستغرق: {time}',
      'reviewMissed': 'الأسئلة الخاطئة',
      'reviewBookmarks': 'المحفوظة',
      'reviewEmptyMissed': 'لا توجد أسئلة خاطئة، عمل ممتاز.',
      'reviewEmptyBookmarks': 'لا توجد أسئلة محفوظة بعد، اضغط على أيقونة الحفظ في أي سؤال.',
      'reviewCleared': 'يُزال من الخاطئة بعد إجابتين صحيحتين متتاليتين',
      'searchHint': 'ابحث في الأسئلة والمنافذ والاختصارات…',
      'searchPrompt': 'اكتب حرفين على الأقل للبحث في كل البنك.',
      'searchEmpty': 'لا نتائج، جرّب كلمة أخرى.',
      'statsTitle': 'إحصاءاتك',
      'statsAnswered': 'المُجاب عنها',
      'statsAccuracy': 'الدقة',
      'statsByCategory': 'الدقة حسب القسم',
      'statsExams': 'سجل الاختبارات',
      'statsNoAnswers': 'لم تُسجّل أي إجابة بعد، تدريب قصير يملأ هذه الصفحة.',
      'statsNoExams': 'لم تؤدِّ أي اختبار بعد.',
      'statsPassed': 'نجاح',
      'statsFailed': 'رسوب',
      'statsBestCategory': 'أقوى موضوع',
      'statsWorstCategory': 'يحتاج إلى جهد',
      'settingsTitle': 'الإعدادات',
      'settingsTheme': 'المظهر',
      'themeSystem': 'النظام',
      'themeLight': 'فاتح',
      'themeDark': 'داكن',
      'settingsDailyGoal': 'الهدف اليومي',
      'settingsDailyGoalSub': '{q} يوميًا',
      'settingsReset': 'مسح كل التقدم',
      'settingsResetConfirm': 'سيحذف هذا كل الإجابات والسلسلة ونتائج الاختبارات، هل أنت متأكد؟',
      'settingsResetYes': 'امسح كل شيء',
      'cancel': 'إلغاء',
      'settingsShare': 'شارك التطبيق',
      'settingsRate': 'قيّم التطبيق',
      'settingsAbout': 'حول التطبيق وإخلاء المسؤولية',
      'settingsPrivacy': 'الخصوصية',
      'settingsPrivacyBody': 'تُحفظ الأسئلة والإجابات والتقدم على هاتفك ولا تُرفع، لا حاجة إلى حساب، تتولى متجر التطبيقات عملية الشراء، ولا نطّلع على بيانات الدفع.',
      'developedBy': 'تطوير رويدنت',
      'customAppPitch': 'اطلب تطبيق جوال مخصصًا لنشاطك',
      'contactWhatsapp': 'واتساب',
      'website': 'الموقع',
      'version': 'الإصدار {v}',
      'disclaimerTitle': 'حول التطبيق وإخلاء المسؤولية',
      'disclaimerBody': 'يحتوي هذا التطبيق على أسئلة تدريبية كتبتها رويدنت ومنسجمة مع أهداف اختبارات كومبتيا العامة (الإصدار الثامن)، وهي ليست أسئلة الاختبار الرسمية، ولا يعرف أحد خارج كومبتيا الأسئلة الفعلية لاختبارك.\n\nتتغير أهداف الاختبار بين الإصدارات، راجع دائمًا أهداف كومبتيا الرسمية قبل الاعتماد على أي تفاصيل.\n\nيعرض كل سؤال مرجع الهدف الذي يقيسه لتتحقق منه بنفسك.\n\nهذا التطبيق مستقل، وهو غير تابع لشركة كومبتيا ولا ترعاه أو تعتمده، وكومبتيا وسيكيوريتي بلس علامتان تجاريتان لشركة كومبتيا.',
      'disclaimerAccept': 'فهمت',
      'ok': 'حسنًا',
      'done': 'تم',
      'seeAll': 'عرض الكل',
      'emptyCategoryBody': 'أسئلة هذا القسم قيد الكتابة وستصدر في تحديث.',
      'close': 'إغلاق',
      'back': 'رجوع',
      'continue': 'متابعة',
      'retry': 'إعادة المحاولة',
      'welcomeTitle': 'استعد لاختبار سيكيوريتي بلس',
      'welcomeSub': 'تدريب يتبع تقدمك، مع شرح لكل إجابة ومصدرها.',
      'welcomeB1': 'أسئلة أصلية متوافقة مع أهداف اختبار كومبتيا العامة',
      'welcomeB2': 'اختبارات تجريبية بوقت محدد ودرجة النجاح الحقيقية',
      'welcomeB3': 'تابع تقدمك ومواضيعك الضعيفة',
      'settingsLanguage': 'اللغة',
      'langSystem': 'لغة الجهاز',
      'translatedNote': 'التطبيق والشروح مترجمان، تبقى الأسئلة وخيارات الإجابة بالإنجليزية، مثل الاختبار الحقيقي.',
      'dateTitle': 'متى اختبارك؟',
      'dateSub': 'نستخدم ذلك لضبط وتيرة دراستك.',
      'date_soon': 'خلال أسبوعين',
      'date_month': 'خلال شهر',
      'date_later': 'بعد شهر إلى 3 أشهر',
      'date_none': 'لا موعد بعد',
      'goalTitle': 'اختر هدفًا يوميًا',
      'goalSub': 'عادة يومية صغيرة أفضل من مذاكرة اللحظة الأخيرة.',
      // Two counts in one sentence, so each arrives already inflected: {q} is
      // "3 أسئلة" or "سؤال واحد", {d} is "14 يومًا" or "يوم واحد".
      'goalPlan': '{q} يوميًا تغطي كل الأسئلة وعددها {total} في نحو {d}.',
      'paywallTitle': 'افتح كل شيء لاختبارك',
      'paywallLimitTitle': 'استخدمت اختبار اليوم التجريبي المجاني',
      'paywallResultTitle': 'هل أنت جاهز للاختبار التجريبي التالي؟',
      'paywallSub': 'المجاني: 100 سؤال في كل مجال واختبار تجريبي واحد يوميًا، و«برو» يفتح كل الأسئلة ويزيل الحدود.',
      'paywallB1': 'كل الأسئلة 2328 في كل المجالات واختبارات تجريبية بلا حد',
      'paywallB2': 'تدريب نقاط الضعف والتحدي والتشخيص',
      'paywallB3': 'يدعم التطوير المستمر',
      'paywallB4': 'قراءة صوتية لكل سؤال',
      'plansUnavailable': 'تعذّر تحميل الخطط، تحقق من اتصالك وحاول مرة أخرى.',
      'perWeek': '{price} أسبوعيًا',
      'perMonth': '{price} شهريًا',
      'plan_pro_weekly': 'أسبوعي',
      'plan_pro_monthly': 'شهري',
      'plan_pro_yearly': 'سنوي',
      'plan_pro_lifetime': 'مدى الحياة',
      'planLifetimeNote': 'دفعة واحدة، وهو لك للأبد',
      'planRenewsWeekly': 'يتجدد كل أسبوع حتى تلغيه',
      'planRenewsMonthly': 'يتجدد كل شهر حتى تلغيه',
      'planRenewsYearly': 'يتجدد كل سنة حتى تلغيه',
      'planRecommended': 'موصى به',
      'ctaTrial': 'ابدأ التجربة المجانية',
      'ctaContinue': 'متابعة',
      'purchaseFailed': 'لم تكتمل عملية الشراء، لم يُخصم منك شيء.',
      'restorePurchases': 'استعادة المشتريات',
      'restoreOk': 'تمت استعادة المشتريات',
      'restoreNone': 'لا توجد مشتريات لاستعادتها',
      'legalSub': 'تتجدد الاشتراكات الأسبوعية والشهرية والسنوية تلقائيًا بالسعر المعروض حتى تلغيها، ويُخصم المبلغ من حسابك في المتجر، وإذا تضمّن تجربة مجانية فسيُخصم المبلغ عند انتهائها ما لم تلغِ قبل ذلك، يعرض المتجر مدة التجربة وتاريخ الخصم قبل أن تؤكد، يمكنك الإدارة أو الإلغاء في أي وقت من إعدادات حسابك في المتجر.',
      'legalOneOff': 'دفعة واحدة تُخصم من حسابك في المتجر، لا تتجدد.',
      'welcomeOffer': 'عرض خصم خاص',
      'plan_pro_yearly_discount': 'سنوي (خصم)',
      'plan_pro_lifetime_discount': 'مدى الحياة (خصم)',
      'lockedTitle': 'هذا مقفل في المستوى المجاني',
      'lockedBody': '{free} من {total} سؤال في هذا المجال مفتوحة، و{locked} مقفلة.',
      'lockedProBody': 'هذا الوضع جزء من «برو». المجاني يشمل 100 سؤال في كل مجال واختبارًا تجريبيًا واحدًا يوميًا.',
      'freeLockedCounts': '{free} مجاني · {locked} مقفل',
      'lockedCount': '{locked} مقفل',
      'unlockWithPro': 'افتح كل شيء مع «برو»',
      'watchAdUnlock': 'شاهد إعلانًا وافتح {n} أسئلة إضافية في هذا المجال',
      'adUnavailable': 'لا يوجد إعلان متاح الآن. لم يُفتح شيء.',
      'adRewardEarned': 'فُتحت {n} أسئلة إضافية في هذا المجال.',
      'proModeLocked': 'وضع «برو»',
      'proUpgrade': 'الترقية إلى برو',
      'proActive': 'برو مفعّل',
      'examSuffix': 'اختبار',
      'suffixNew': 'جديدة',
      'suffixMissed': 'خاطئة',
      'cat_d1': 'المفاهيم الأمنية العامة',
      'cat_d2': 'التهديدات والهجمات',
      'cat_d3': 'البنية الأمنية',
      'cat_d4': 'العمليات الأمنية',
      'cat_d5': 'إدارة برامج الأمن',
      'guide_d1_title': '''المفاهيم الأمنية العامة (16%)''',
      'guide_d1_body': '''هذا المجال أساس الاختبار: أنواع الضوابط الأمنية، وإدارة التغيير، والحلول التشفيرية.

طريقة الدراسة:
تعلم تسمية نوع الضابط لأي مثال: تقني أو إداري أو تشغيلي أو مادي، وقائي أو كاشف أو تصحيحي.
في التشفير، اعرف ما يثبته كل أداة: التجزئة تعطي السلامة، والتوقيعات تعطي عدم الإنكار، والشهادات تربط المفاتيح بالهويات.

انتبه إلى:
الفرق بين تمليح التجزئة وإطالة المفتاح.
المتماثل مقابل غير المتماثل.
لماذا تسبق موافقات التغيير النشر.''',
      'guide_d2_title': '''التهديدات والثغرات والهجمات (24%)''',
      'guide_d2_body': '''أكبر مجال بعد العمليات: جهات التهديد، ونواقل الهجوم، ومؤشرات النشاط الخبيث، والثغرات، ومخاطر الذكاء الاصطناعي.

طريقة الدراسة:
لكل هجوم، احفظ سطرًا عن كيفية عمله وسطرًا عن كيفية اكتشافه.
أنواع التصيد والحقن وهجمات بيانات الاعتماد والبرمجيات الخبيثة حفظ محض.
المؤشرات (النداء المتكرر، السفر المستحيل، استعلامات أسماء النطاقات الغريبة) تكافئ تمييز الأنماط.

انتبه إلى:
الفرق بين أصناف الثغرات: حقن قواعد البيانات، والبرمجة النصية عبر المواقع، وتزوير الطلبات من الخادم، واجتياز المسار.
الفرق بينها وبين دوافع جهات التهديد.''',
      'guide_d3_title': '''البنية الأمنية (19%)''',
      'guide_d3_body': '''الأمان من جهة التصميم: نماذج البنية، والبنية التحتية الآمنة، وحماية البيانات، والمرونة والتعافي.
معظم أسئلة المنافذ والبروتوكولات هنا.

طريقة الدراسة:
المنافذ حفظ محض، فدربها يوميًا في جولات قصيرة.
في أسئلة التصميم، اسأل ما الذي يحميه السيناريو: السرية أم التوفر أم السلامة.
ثم اختر أبسط ضابط يحققه.

انتبه إلى:
مستويات مصفوفات الأقراص.
أنواع النسخ الاحتياطي.
مستويات المواقع (الساخن والدافئ والبارد): تختلف فقط في الكلفة مقابل سرعة التعافي.''',
      'guide_d4_title': '''العمليات الأمنية (27%)''',
      'guide_d4_body': '''أكبر مجال: التحصين، والمراقبة، وإدارة الثغرات، والهوية والوصول، والتشغيل الآلي، والاستجابة للحوادث، والتحقيقات.

طريقة الدراسة:
احفظ ترتيب الاستجابة للحوادث عن ظهر قلب: التحضير، ثم الكشف، ثم الاحتواء، ثم التعافي، ثم الدروس المستفادة.
تدرب على قراءة سيناريوهات السجلات: ما الذي انطلق، وماذا يعني، وما أول خطوة.
في أسئلة الهوية، تفوز غالبًا إجابة الامتياز الأدنى.

انتبه إلى:
أدوار إدارة معلومات الأمن.
كشف الاستجابة على الأجهزة.
التنسيق والأتمتة والاستجابة.
التعامل مع الأدلة: ترتيب التطاير وسلسلة الحفظ.
ترتيب معالجة الثغرات: تحديد، ثم أولوية، ثم معالجة، ثم تحقق.''',
      'guide_d5_title': '''إدارة برامج الأمن والإشراف (14%)''',
      'guide_d5_body': '''جانب الأعمال: الحوكمة، والمخاطر، والامتثال، ومخاطر الأطراف الثالثة، والتدقيق، والتوعية الأمنية.

طريقة الدراسة:
اعرف وظيفة كل وثيقة: السياسات تضع القواعد، والمعايير تضع المتطلبات، والإجراءات تضع الخطوات.
في المخاطر، تدرب على الحساب حتى يصبح آليًا: التوقع المنفرد للخسارة، والخسارة السنوية المتوقعة، ومعدل الحدوث السنوي.
احفظ استجابات المخاطر: القبول، والتجنب، والنقل، والتخفيف.

انتبه إلى:
أسئلة الأطراف الثالثة: مراجعات الموردين والاتفاقيات.
مفاهيم الخصوصية: البيانات الشخصية مقابل البيانات الصحية المحمية، ومالك البيانات مقابل أمينها.''',
      'questionsEnglishNote': 'الأسئلة والشروح بالإنجليزية، كما في الاختبار الحقيقي. أما التطبيق فواجهته بلغتك.',
      'settingsWhatsNew': '''ما الجديد''',
      'whatsNewTitle': '''ما الجديد''',
      'whatsNewBody': '''أصبح بنك الأسئلة منظمًا بحسب المجالات الخمسة الرسمية لاختبار سيكيوريتي بلس الإصدار الثامن:
المفاهيم الأمنية العامة، والتهديدات والثغرات والهجمات، والبنية الأمنية، والعمليات الأمنية، وإدارة البرامج والإشراف.

أنواع جديدة من الأسئلة في التدريب:
رتب خطوات الاستجابة للحوادث.
طابق المصطلحات مع معانيها.

كل سؤال ما زال يحمل شرحه ومرجعه المصدري.
تجد دليل دراسة قصيرًا لكل مجال في الإعدادات ضمن أدلة الدراسة.''',
      'settingsGuides': '''أدلة الدراسة''',
      'guidesTitle': '''أدلة الدراسة''',
      'guidesSub': '''توجيه قصير لكل مجال من مجالات الأسئلة قبل بدء التدريب.''',
    },
  };
}

extension Tr on BuildContext {
  /// Localised category title, falling back to the manifest title.
  String cat(String id, String fallback) {
    final v = Strings.of(this).t('cat_$id');
    return v == 'cat_$id' ? fallback : v;
  }


  String tr(String key, [Map<String, String> args = const {}]) =>
      Strings.of(this).t(key, args);
}
