import 'package:material_ui/material_ui.dart';

/// The glyph a category's own icon name draws. The name comes from the app's
/// content file, so a category added there picks a picture here instead of
/// every card sharing one stock glyph.
///
/// A name with no arm draws [Icons.category]: a new category must still draw
/// something rather than crash, and the test beside this file fails when the
/// content names a glyph that is missing.
IconData categoryIcon(String name) => switch (name) {
      'architecture' => Icons.architecture,
      'bug_report' => Icons.bug_report,
      'policy' => Icons.policy,
      'settings_suggest' => Icons.settings_suggest,
      'shield' => Icons.shield,
  _ => Icons.category,
};
