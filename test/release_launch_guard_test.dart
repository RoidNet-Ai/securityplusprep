import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Regression guard for the 1.0.0+2 launch crash: the release build died
/// before Flutter started because R8 full mode stripped Room's generated
/// WorkDatabase_Impl (AdMob pulls in androidx.work, initialised by
/// androidx.startup). The debug emulator walk could not see it. These
/// rules must stay in proguard-rules.pro while minify/R8 full mode is on.
void main() {
  test('proguard keeps WorkManager/Room startup classes', () {
    final rules = File('android/app/proguard-rules.pro').readAsStringSync();
    expect(rules, contains('-keep class androidx.work.** { *; }'));
    expect(rules,
        contains('-keep class * extends androidx.room.RoomDatabase'));
    expect(rules, contains('@androidx.room.*'));
  });

  test('release build still minifies (guard is not bypassed)', () {
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    expect(gradle, contains('isMinifyEnabled = true'));
    expect(gradle, contains('proguard-rules.pro'));
  });
}
