// Guard for the iPad defect Omar's store set exposed: content huddled in
// the top half of a tall tablet canvas, small text, lower half empty.
// The phone layout must stay exactly as shipped.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/tablet_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('iPad home fills the canvas with readable type',
      (tester) async {
    await loadAppFonts();
    await pumpHomeAt(tester, const Size(1024, 1366));

    // Real bank loaded, or this passes over nothing.
    expect(find.byType(InkWell), findsWidgets);

    // Content column centred and capped, not stretched edge to edge.
    final scaffold = tester.getRect(find.byType(Scaffold));
    expect(scaffold.width, lessThanOrEqualTo(960));
    expect(scaffold.left, greaterThan(0));

    // Type larger: theme body text is 1.3x its phone size, with the
    // system text scale still applying on top, never pinned.
    final context = tester.element(find.byType(Scaffold));
    final body = Theme.of(context).textTheme.bodyMedium?.fontSize ?? 0;
    expect(body, greaterThan(17),
        reason: 'tablet body text must read larger than the phone 13.5');

    // Fill: visible content reaches into the lower part of the canvas.
    // Before the fix the last row ended near half height.
    var lowest = 0.0;
    for (final e in find.byType(Text).evaluate()) {
      final rect = tester.getRect(find.byWidget(e.widget));
      if (rect.bottom <= 1366 && rect.bottom > lowest) {
        lowest = rect.bottom;
      }
    }
    expect(lowest, greaterThan(1050),
        reason: 'home content ends at $lowest of 1366: lower half empty');
  });

  testWidgets('phone home is untouched by the tablet layout',
      (tester) async {
    await loadAppFonts();
    await pumpHomeAt(tester, const Size(390, 844));

    final scaffold = tester.getRect(find.byType(Scaffold));
    expect(scaffold.width, 390);
    expect(scaffold.left, 0);
    final context = tester.element(find.byType(Scaffold));
    expect(Theme.of(context).textTheme.bodyMedium?.fontSize, 13.5);
  });
}
