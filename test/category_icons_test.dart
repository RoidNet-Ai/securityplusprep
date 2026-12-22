import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:securityplusprep/core/ui/category_icons.dart';

/// Regression guard: the content file names a glyph per category, and a name
/// with no arm falls to the default, so the card draws a generic icon instead
/// of the one the content asked for.
void main() {
  test('every category icon name in the content has its own glyph', () {
    final names = <String>{};
    void walk(Object? node) {
      if (node is Map) {
        for (final entry in node.entries) {
          if (entry.key == 'icon' && entry.value is String) {
            names.add(entry.value as String);
          } else {
            walk(entry.value);
          }
        }
      } else if (node is List) {
        for (final item in node) {
          walk(item);
        }
      }
    }

    for (final file in Directory('assets')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.json'))) {
      walk(jsonDecode(file.readAsStringSync()));
    }
    expect(names, isNotEmpty, reason: 'the content names no icons at all');

    const unmapped = '__no_category_is_named_this__';
    final fallback = categoryIcon(unmapped);
    for (final name in names) {
      expect(categoryIcon(name), isNot(fallback),
          reason: "category icon '$name' has no arm in categoryIcon()");
    }
  });
}
