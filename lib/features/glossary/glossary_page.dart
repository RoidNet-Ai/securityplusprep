import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/ui/page_body.dart';

import '../../core/l10n/digits.dart';
import '../../core/l10n/strings.dart';

/// Acronym glossary. Users keep telling every prep app the same thing: the
/// questions are full of acronyms nobody spells out. This screen lists them
/// with the plain expansion and the Arabic meaning, searchable.
final glossaryProvider = FutureProvider<List<Map<String, String>>>((ref) async {
  final raw = await rootBundle.loadString('assets/glossary.json');
  final list = jsonDecode(raw) as List<dynamic>;
  return [
    for (final e in list) (e as Map<String, dynamic>).map((k, v) => MapEntry(k, '$v')),
  ];
});

class GlossaryPage extends ConsumerStatefulWidget {
  const GlossaryPage({super.key, this.initialQuery = ''});

  /// When opened from a question, the acronym in the question is pre-filled.
  final String initialQuery;

  @override
  ConsumerState<GlossaryPage> createState() => _GlossaryPageState();
}

class _GlossaryPageState extends ConsumerState<GlossaryPage> {
  late final TextEditingController _ctl =
      TextEditingController(text: widget.initialQuery);
  late String _q = widget.initialQuery.toUpperCase();

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final all = ref.watch(glossaryProvider).value ?? const <Map<String, String>>[];
    final items = _q.isEmpty
        ? all
        : all
            .where((e) =>
                (e['term'] ?? '').toUpperCase().contains(_q) ||
                (e['expansion'] ?? '').toUpperCase().contains(_q))
            .toList();
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('glossaryTitle'))),
      body: PageBody(maxWidth: 1100, child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _ctl,
              autofocus: widget.initialQuery.isEmpty,
              textCapitalization: TextCapitalization.characters,
              decoration: InputDecoration(
                hintText: context.tr('glossarySearch'),
                prefixIcon: const Icon(Icons.search, size: 20),
                isDense: true,
              ),
              onChanged: (v) => setState(() => _q = v.trim().toUpperCase()),
            ),
          ),
          Expanded(
            child: items.isEmpty
                ? Center(
                    child: Text(context.tr('glossaryEmpty'),
                        style: theme.textTheme.bodyMedium),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => Divider(
                        color: theme.colorScheme.outlineVariant, height: 1),
                    itemBuilder: (context, i) {
                      final e = items[i];
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(e['term'] ?? '',
                                style: theme.textTheme.titleSmall),
                            const SizedBox(height: 2),
                            Text(e['expansion'] ?? '',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant)),
                            const SizedBox(height: 2),
                            Text(localizeDigits(e['ar'] ?? '', 'ar'),
                                textDirection: TextDirection.rtl,
                                style: theme.textTheme.bodySmall),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      )),
    );
  }
}
