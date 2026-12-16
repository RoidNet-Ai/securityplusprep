// The home list is a lazy ListView, so nothing below the fold is built until
// the user scrolls to it. This test seeds the question repository through the
// same override the screenshot test uses, asserts the seed is real, scrolls to
// the bottom and reads the last row. A test that asserts only the top of the
// page says nothing about the rest of it, which is the rule in README.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:securityplusprep/core/data/question_repository.dart';
import 'package:securityplusprep/core/l10n/strings.dart';
import 'package:securityplusprep/core/state/app_state.dart';
import 'package:securityplusprep/core/theme/app_theme.dart';
import 'package:securityplusprep/features/home/home_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('the home list builds its last row after a scroll',
      (tester) async {
    // Seeded, so the shuffle is deterministic and the bank is the real one.
    final repo = QuestionRepository(shuffleSeed: 7);
    SharedPreferences.setMockInitialValues({'onboarded': true});
    final prefs = await SharedPreferences.getInstance();

    // A 390x640 dp phone, not the 390x844 the screenshots use: at the taller
    // size the whole home list fits on screen and there is nothing below the
    // fold to prove.
    tester.view.physicalSize = const Size(1170, 1920);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    // The seed has to be real before anything below means something: an empty
    // bank renders a home page with no rows and this test would pass over
    // nothing.
    final categories = await tester.runAsync(() => repo.categories()) ?? [];
    final all = await tester.runAsync(() => repo.allQuestions()) ?? [];
    // Read the expected numbers out of the bank rather than typing them here.
    // A count typed into this file has to be edited on every content batch, and
    // a test that needs maintenance for a reason unrelated to what it checks
    // stops being run. What this proves is that the repository loaded the bank
    // that is on disk, whatever its size.
    final manifest = jsonDecode(
        File('assets/questions/manifest.json').readAsStringSync()) as Map;
    var banked = 0;
    for (final c in manifest['categories'] as List) {
      final id = (c as Map)['id'] as String;
      banked += ((jsonDecode(File('assets/questions/$id.json').readAsStringSync())
              as Map)['questions'] as List)
          .length;
    }
    expect(banked, greaterThan(1000),
        reason: 'the bank files did not load, so this test would pass over '
            'nothing');
    expect(categories.length, (manifest['categories'] as List).length,
        reason: 'the repository dropped or invented a category row');
    expect(all.length, banked,
        reason: 'the repository loaded ${all.length} questions and the bank '
            'files hold $banked');

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          prefsProvider.overrideWithValue(prefs),
          questionRepositoryProvider.overrideWithValue(repo),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.forLocale(AppTheme.build(Brightness.light), const Locale('en')),
          locale: const Locale('en'),
          supportedLocales: const [Locale('en'), Locale('es'), Locale('ar')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: const HomePage(),
        ),
      ),
    );
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 600)));
    await tester.pumpAndSettle();

    // The label is read from the string table, not guessed.
    final lastRowLabel = Strings('en').t('homeQuickDaily');
    expect(lastRowLabel, isNotEmpty, reason: 'the string table has no daily label');

    // One row per category is in the tree at the top of the page.
    expect(find.byType(ListView), findsOneWidget);
    final list = find.byType(ListView);
    final lastRowBefore = find.text(lastRowLabel);
    expect(lastRowBefore, findsNothing,
        reason: 'the last row is already built at this size, so this test is not '
            'proving anything about lazy building: shrink the view or add rows');

    // Scroll to the bottom, in steps (the rewarded card made the list
    // taller; keep dragging until the last row is built).
    for (var i = 0; i < 30 && find.text(lastRowLabel).evaluate().isEmpty; i++) {
      await tester.drag(list, const Offset(0, -400));
      await tester.pumpAndSettle();
    }

    expect(find.text(lastRowLabel), findsOneWidget,
        reason: 'the last row of the home list never built after scrolling to '
            'the bottom');
    // Scroll back up: lazy rows above unbuild at the bottom, so the domain
    // rows are checked where they live.
    for (var i = 0; i < 30; i++) {
      await tester.drag(list, const Offset(0, 400));
      await tester.pumpAndSettle();
    }
    // And the domain rows above it are still there, not replaced by it.
    for (final c in categories) {
      final title = Strings('en').t('cat_${c.id}');
      final shown = title == 'cat_${c.id}' ? c.title : title;
      // findsWidgets, not findsOneWidget: the weakest-area card at the top of the
      // page names one of these domains too, so a count of exactly one depends on
      // whether that card is still built at this scroll offset. That is an
      // accident of the list's length, not the property under test, which is that
      // the row is still there after the scroll. Dropping the two duplicate quick
      // actions shortened the page enough to keep the card alive and expose it.
      expect(find.text(shown), findsWidgets,
          reason: 'domain row "${c.title}" is missing after the scroll');
    }
  });
}
