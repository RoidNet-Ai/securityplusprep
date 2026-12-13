// A control whose only content is an icon is invisible to a screen reader and
// unaddressable to an automated tap unless it carries a name. IconButton is
// only one way to write one: an InkWell around an Icon is the other, and a
// sweep that reads only IconButton misses it. This checks both, at runtime on
// every screen, and the checker itself is tested with a silent control and a
// named one.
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

bool _isControl(Element e) =>
    e.widget is InkWell ||
    e.widget is GestureDetector ||
    e.widget is IconButton;

/// Every control on screen that shows only an icon and has no name: no tooltip,
/// no semantics label, no text in its subtree.
List<String> unnamedControls(WidgetTester tester) {
  final offenders = <String>[];
  final controls = tester.allElements.where(_isControl).toList();
  for (final e in controls) {
    // A control inside another control is part of that control's target.
    var nested = false;
    e.visitAncestorElements((ancestor) {
      if (_isControl(ancestor)) {
        nested = true;
        return false;
      }
      return true;
    });
    if (nested) {
      continue;
    }

    var hasIcon = false;
    var hasText = false;
    // An Icon paints itself through a Text, so the walk must stop at the icon
    // rather than count its own glyph as a label.
    void visit(Element node) {
      if (node.widget is Icon) {
        hasIcon = true;
        return;
      }
      if (node.widget is Text || node.widget is RichText) hasText = true;
      node.visitChildren(visit);
    }

    e.visitChildren(visit);
    if (!hasIcon || hasText) {
      continue;
    }

    final button = e.widget is IconButton ? e.widget as IconButton : null;
    final tooltip = (button?.tooltip ?? '').trim();
    // A name can come from the control's own subtree (a Tooltip, a Semantics
    // label, a Text) or from a Semantics wrapper around it.
    var labelled = tooltip.isNotEmpty;
    void named(Element node) {
      final w = node.widget;
      if (w is Tooltip) labelled = true;
      if (w is Semantics && (w.properties.label ?? '').trim().isNotEmpty) {
        labelled = true;
      }
    }

    void deep(Element n) {
      if (n.widget is Icon) return;
      named(n);
      n.visitChildren(deep);
    }

    e.visitChildren(deep);
    // Only the wrappers immediately around the control count. Walking to the
    // root would pick up the route's own semantics and make every silent
    // control look named, which is the trap this guard exists to avoid.
    e.visitAncestorElements((ancestor) {
      // Stop at the page: above it sits the route's own semantics, and reading
      // that would name every silent control on the screen.
      if (ancestor.widget is Scaffold) return false;
      named(ancestor);
      return true;
    });
    if (!labelled) {
      offenders.add('${e.widget.runtimeType} around an icon, no name');
    }
  }
  return offenders;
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

  testWidgets('the checker catches a silent control and passes a named one',
      (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Column(children: [
          InkWell(onTap: () {}, child: const Icon(Icons.close)),
          Tooltip(
            message: 'Add',
            child: InkWell(onTap: () {}, child: const Icon(Icons.add)),
          ),
          InkWell(onTap: () {}, child: const Text('Open')),
        ]),
      ),
    ));
    await tester.pumpAndSettle();
    expect(unnamedControls(tester), hasLength(1),
        reason: 'the silent icon is caught, the named and the text ones pass');
    handle.dispose();
  });

  testWidgets('every icon-only control on every screen has a name',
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
      seen += tester.allElements.where(_isControl).length;
      for (final bad in unnamedControls(tester)) {
        unnamed.add('$route $bad');
      }
    }
    handle.dispose();
    expect(seen, greaterThan(0), reason: 'the walk found controls');
    expect(unnamed, isEmpty,
        reason:
            'icon-only controls with no accessible name: ${unnamed.join(', ')}');
  });
}
