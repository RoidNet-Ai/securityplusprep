// Every placeholder a locale's string writes must be supplied by every call
// site that uses that key.
//
// The Arabic table takes some counts twice: a numeral and the counted noun
// already inflected for it ("25" and "٢٥ سؤالًا"), because Arabic changes the
// noun with the number. That is deliberate, and it means a locale's placeholders
// are not the same set as English's. The failure this guards is the other
// direction: a call site that passes only 'n' while the Arabic entry writes {q}
// renders a literal "{q}" on an Arabic screen, and nothing else here would see
// it, because the string is present and the digits are fine.
//
// So this reads the call sites out of the source rather than trusting a list,
// and it checks each locale against the arguments actually passed.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:securityplusprep/core/l10n/strings.dart';

final _placeholder = RegExp(r'\{([a-zA-Z0-9_]+)\}');
final _call = RegExp(r"""tr\(\s*'([a-zA-Z0-9_\.]+)'\s*,\s*\{""");

/// The argument names of the map literal that starts at [open] (its index).
Set<String> _argsOf(String source, int open) {
  var depth = 0;
  var end = -1;
  for (var i = open; i < source.length; i++) {
    if (source[i] == '{') {
      depth++;
    } else if (source[i] == '}') {
      depth--;
      if (depth == 0) {
        end = i;
        break;
      }
    }
  }
  if (end < 0) return <String>{};
  final body = source.substring(open + 1, end);
  return {
    for (final m in RegExp(r"'([a-zA-Z0-9_]+)'\s*:").allMatches(body)) m.group(1)!,
  };
}

void main() {
  test('every call site supplies every placeholder its locales write', () {
    final callSites = <String, Set<String>>{};
    var calls = 0;
    for (final file in Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))) {
      final source = file.readAsStringSync();
      for (final m in _call.allMatches(source)) {
        final key = m.group(1)!;
        calls++;
        final args = _argsOf(source, m.end - 1);
        callSites.putIfAbsent(key, () => <String>{}).addAll(args);
      }
    }
    expect(calls, greaterThanOrEqualTo(15),
        reason: 'only $calls call sites were found, which is too few to be the '
            'app, so a pass here would mean nothing');
    expect(callSites.length, greaterThanOrEqualTo(10),
        reason: 'only ${callSites.length} distinct keys were found');

    final offenders = <String>[];
    Strings.debugTable.forEach((code, table) {
      table.forEach((key, value) {
        final written = {
          for (final m in _placeholder.allMatches(value)) m.group(1)!,
        };
        if (written.isEmpty) return;
        final supplied = callSites[key];
        if (supplied == null) return; // No call site in this app; nothing to check.
        for (final name in written) {
          if (!supplied.contains(name)) {
            offenders.add('$code "$key" writes {$name}, and the call site '
                'passes only ${supplied.toList()..sort()}');
          }
        }
      });
    });
    expect(offenders, isEmpty,
        reason: 'these strings would show a literal placeholder on screen:\n'
            '${offenders.join('\n')}');
  });
}
