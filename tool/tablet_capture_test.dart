// Capture lane only (run by tablet_proof.yml with --update-goldens):
// writes the iPad and phone home frames for visual review. Assertions
// live in test/tablet_layout_test.dart; pixels are not compared in CI.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test/support/tablet_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('capture iPad home', (tester) async {
    await loadAppFonts();
    await pumpHomeAt(tester, const Size(1024, 1366));
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('../test/screenshots/tablet-home-ar.png'));
  });

  testWidgets('capture phone home', (tester) async {
    await loadAppFonts();
    await pumpHomeAt(tester, const Size(390, 844));
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('../test/screenshots/phone-home-ar.png'));
  });
}
