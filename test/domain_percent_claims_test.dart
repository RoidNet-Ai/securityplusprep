// The domain percentages are printed in three places: the weights the app
// builds the paper from (AppConfig.domainWeights), the manifest subtitle the
// category list shows, and the title of each domain guide in three languages.
// Nothing tied them together, so the guide could promise 16% while the paper
// weighted that domain differently, and every test would stay green.
//
// This test reads all three and fails when they disagree.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:securityplusprep/core/config/app_config.dart';
import 'package:securityplusprep/core/l10n/digits.dart';
import 'package:securityplusprep/core/l10n/strings.dart';

void main() {
  final manifest = jsonDecode(
      File('assets/questions/manifest.json').readAsStringSync()) as Map;
  final categories = (manifest['categories'] as List).cast<Map>();

  test('the manifest percentages are the weights the paper uses', () {
    expect(categories.length, AppConfig.domainWeights.length,
        reason: 'the manifest lists ${categories.length} categories and the '
            'app weights ${AppConfig.domainWeights.length}');
    for (var i = 0; i < categories.length; i++) {
      final shown = RegExp(r'(\d+)%')
          .firstMatch(categories[i]['subtitle'] as String)
          ?.group(1);
      expect(shown, isNotNull,
          reason: 'the manifest subtitle for ${categories[i]['id']} states no '
              'percentage');
      final weight = (AppConfig.domainWeights[i] * 100).round();
      expect(int.parse(shown!), weight,
          reason: 'the manifest says ${categories[i]['id']} is $shown% and the '
              'paper weights it $weight%');
    }
  });

  test('every language prints the percentage the weight gives', () {
    for (final locale in ['en', 'es', 'ar']) {
      for (var i = 0; i < AppConfig.domainWeights.length; i++) {
        final weight = (AppConfig.domainWeights[i] * 100).round();
        final title =
            Strings(locale).t('guide_d${i + 1}_title').replaceAll('\n', ' ');
        // Arabic writes ١٦٪, so compare the number as that language writes it.
        expect(title, contains(localizeDigits('$weight', locale)),
            reason: '$locale guide title for d${i + 1} does not say $weight%: '
                '"$title"');
      }
    }
  });
}
