// "Why does it forget my progress" is in the reviews of every competing app.
// The app keeps everything on the device and nothing in the cloud, so the whole
// promise rests on one thing: what a user does survives a restart. This drives
// the real notifier, throws the app away, and reads it back from a fresh start.
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:securityplusprep/app.dart';
import 'package:securityplusprep/core/state/app_state.dart';

Future<SharedPreferences> _start(WidgetTester tester) async {
  tester.view.physicalSize = const Size(900, 3600);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(ProviderScope(
    overrides: [prefsProvider.overrideWithValue(prefs)],
    child: const CdlPrepApp(),
  ));
  await tester.pumpAndSettle();
  return prefs;
}

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(CdlPrepApp)));

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({
      'progress_v1': jsonEncode({
        'onboarded': true,
        'disclaimerAccepted': true,
        'welcomeShown': true,
        'firstPaywallShown': true,
        'localeCode': 'en',
        'dailyGoal': 20,
      }),
    });
  });

  testWidgets('answers, bookmarks, goal and language survive a restart',
      (tester) async {
    await _start(tester);
    final first = _container(tester);
    final notifier = first.read(progressProvider.notifier);
    await notifier.recordAnswer('d1q-0001', true);
    await notifier.recordAnswer('d1q-0002', false);
    await notifier.toggleBookmark('d1q-0003');
    await notifier.setDailyGoal(35);
    await notifier.setLocale('ar');
    await notifier.setTheme('light');
    await tester.pumpAndSettle();
    first.dispose();

    // A fresh app on the same device: the widget tree is thrown away, which is
    // what closing the app does.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await _start(tester);
    final second = _container(tester).read(progressProvider);

    expect(second.attempts['d1q-0001'], 1, reason: 'the right answer is kept');
    expect(second.correct['d1q-0001'], 1, reason: 'it is kept as correct');
    expect(second.attempts['d1q-0002'], 1, reason: 'the wrong answer is kept');
    expect(second.missedStreak.containsKey('d1q-0002'), isTrue,
        reason: 'it stays in the missed queue');
    expect(second.bookmarks.contains('d1q-0003'), isTrue,
        reason: 'a bookmark survives');
    expect(second.dailyGoal, 35, reason: 'the daily goal survives');
    expect(second.localeCode, 'ar', reason: 'the chosen language survives');
    expect(second.themeCode, 'light', reason: 'the chosen theme survives');
  });

  testWidgets('an exam result survives a restart', (tester) async {
    await _start(tester);
    final first = _container(tester);
    await first.read(progressProvider.notifier).recordExam(const ExamResult(
          categoryId: 'd1',
          correct: 17,
          total: 20,
          passed: true,
          secondsUsed: 1200,
          dateIso: '2026-12-13',
        ));
    await tester.pumpAndSettle();
    first.dispose();

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await _start(tester);
    final exams = _container(tester).read(progressProvider).exams;

    expect(exams, hasLength(1));
    expect(exams.first.correct, 17);
    expect(exams.first.total, 20);
    expect(exams.first.passed, isTrue);
  });
}
