import 'package:material_ui/material_ui.dart';

/// Marks text that is exam content rather than app chrome.
///
/// Content keeps the digits and names the material uses: "TCP 443", "NIST SP
/// 800-88", "SHA-256". That is correct in every locale, so a guard that walks
/// the rendered screen has to be able to tell content from chrome by widget
/// rather than by guessing at the language of a string or keeping a list of
/// strings that are allowed to be Latin. Both of those drift.
///
/// So the stem, the options and the explanation are wrapped in this, and the
/// walk in test/arabic_chrome_digits_test.dart skips any Text under it.
class ExamContent extends StatelessWidget {
  const ExamContent({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}
