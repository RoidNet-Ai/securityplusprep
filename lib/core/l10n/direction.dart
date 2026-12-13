import 'package:material_ui/material_ui.dart';

/// The direction a run of text should be laid out in, taken from the text
/// itself rather than from the screen around it.
///
/// This exists because a neutral character at the end of a paragraph takes the
/// paragraph's direction. An English explanation on an Arabic screen was laid
/// out right to left, so its final full stop landed on the left edge, which for
/// a right-to-left paragraph is the start of the line: the reader saw a sentence
/// that began with a full stop. The string was correct; the layout was not.
///
/// Use it wherever body text can differ in script from the interface: question
/// stems, options, explanations, source lines.
final _arabicLetters = RegExp(r'[\u0621-\u064A]');

TextDirection directionFor(String text) =>
    _arabicLetters.hasMatch(text) ? TextDirection.rtl : TextDirection.ltr;
