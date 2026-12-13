// An icon with no name is invisible to a screen reader and unaddressable to an
// automated tap. Every IconButton must carry a tooltip, which Flutter turns
// into its accessibility label, and the walk below checks the built widget
// tree rather than trusting the source to have kept it.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:securityplusprep/app.dart';
import 'package:securityplusprep/core/state/app_state.dart';

/// The balanced text inside the parentheses that open at [start].
String _inner(String text, int start) {
  var depth = 0;
  for (var i = start; i < text.length; i++) {
    if (text[i] == '(') {
      depth++;
    } else if (text[i] == ')') {
      depth--;
      if (depth == 0) return text.substring(start + 1, i);
    }
  }
  return text.substring(start + 1);
}

void main() {
  test('every IconButton in the source declares a tooltip', () {
    final offenders = <String>[];
    var total = 0;
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));
    for (final f in files) {
      final src = f.readAsStringSync();
      for (final m in RegExp(r'IconButton\s*\(').allMatches(src)) {
        total++;
        final body = _inner(src, m.end - 1);
        if (body.contains('tooltip:') || body.contains('no-name-ok')) {
          continue;
        }
        final line = src.substring(0, m.start).split('\n').length;
        offenders.add('${f.path}:$line');
      }
    }
    expect(total, greaterThan(0), reason: 'the scan found the icon buttons');
    expect(offenders, isEmpty,
        reason: 'IconButton with no tooltip: ${offenders.join(', ')}');
  });

  testWidgets('every icon button on every screen has an accessible name',
      (tester) async {
    tester.view.physicalSize = const Size(900, 3600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({
      'progress_v1': jsonEncode({
        'onboarded': true,
        'disclaimerAccepted': true,
        'welcomeShown': true,
        'firstPaywallShown': true,
        'localeCode': 'en',
      }),
    });
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(ProviderScope(
      overrides: [prefsProvider.overrideWithValue(prefs)],
      child: const CdlPrepApp(),
    ));
    await tester.pumpAndSettle();

    final handle = tester.ensureSemantics();
    final unnamed = <String>[];
    var seen = 0;
    for (final route in const [
      '/home',
      '/practice',
      '/exam',
      '/review',
      '/settings',
      '/search',
      '/stats',
      '/glossary',
      '/guides',
      '/whatsnew',
    ]) {
      appRouter.go(route);
      await tester.pumpAndSettle();
      for (final element in find.byType(IconButton).evaluate().toList()) {
        seen++;
        final button = element.widget as IconButton;
        // Flutter turns a tooltip into the button's accessibility label, so a
        // tooltip is the name. A Semantics wrapper counts too.
        final named = (button.tooltip ?? '').trim().isNotEmpty ||
            tester.getSemantics(find.byWidget(button)).label.trim().isNotEmpty;
        if (!named) {
          final icon = find.descendant(
              of: find.byWidget(button), matching: find.byType(Icon));
          final which = icon.evaluate().isEmpty
              ? 'unknown icon'
              : (icon.evaluate().first.widget as Icon).icon.toString();
          unnamed.add('$route: $which');
        }
      }
    }
    handle.dispose();
    expect(seen, greaterThan(0), reason: 'the walk found icon buttons');
    expect(unnamed, isEmpty,
        reason: 'icon buttons with no accessible name: ${unnamed.join(', ')}');
  });
}
