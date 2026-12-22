import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/ui/page_body.dart';

import '../../core/billing/billing.dart';
import '../../core/data/question_repository.dart';
import '../../core/monetization/free_tier.dart';
import '../../core/state/app_state.dart';
import '../paywall/locked_sheet.dart';
import '../../core/l10n/direction.dart';
import '../../core/l10n/source_text.dart';
import '../../core/l10n/strings.dart';
import '../../core/models/question.dart';
import '../quiz/session.dart';

class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key});

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  String _query = '';
  List<Question> _results = const [];
  bool _searching = false;

  Future<void> _run(String q) async {
    setState(() {
      _query = q;
      _searching = true;
    });
    final results =
        await ref.read(questionRepositoryProvider).search(q);
    if (mounted) {
      setState(() {
        _results = results;
        _searching = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Search results are gated like every entry: locked hits are shown
    // with a lock and open the locked sheet; only open hits can start.
    final all = ref.watch(allQuestionsProvider).value ?? const <Question>[];
    final gate = FreeTierGate(
      bank: all,
      pro: ref.watch(billingProvider).pro,
      rewardedUnlocks: ref.watch(progressProvider).rewardedUnlocks,
    );
    final openResults = gate.unlockedOnly(_results);
    return Scaffold(
      appBar: AppBar(
        // The field is the app bar's whole title, so it needs its own padding:
        // without it the query sits against the screen edge and, in Arabic,
        // the first letter is clipped.
        title: Padding(
          padding: const EdgeInsetsDirectional.only(start: 8, end: 8),
          child: TextField(
            autofocus: true,
            textAlign:
                Directionality.of(context) == TextDirection.rtl
                    ? TextAlign.right
                    : TextAlign.left,
            decoration: InputDecoration(
              hintText: context.tr('searchHint'),
              border: InputBorder.none,
              isDense: true,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              prefixIcon: const Icon(Icons.search, size: 20),
            ),
            onChanged: _run,
          ),
        ),
      ),
      body: PageBody(maxWidth: 1100, child: _searching
          ? const Center(child: CircularProgressIndicator())
          : _results.isEmpty
              // A blank page before the first keystroke reads as a broken
              // screen; say what the field searches.
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      _query.length < 2
                          ? context.tr('searchPrompt')
                          : context.tr('searchEmpty'),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                )
              : LayoutBuilder(
                  builder: (context, box) {
                    // Two columns on a tablet: one full-width strip of results
                    // is a long line to read and leaves the screen half empty.
                    final columns = box.maxWidth >= 900 ? 2 : 1;
                    const gap = 12.0;
                    final cardWidth = columns == 1
                        ? box.maxWidth - 32
                        : (box.maxWidth - 32 - gap) / 2;
                    return SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          FilledButton.icon(
                            icon: const Icon(Icons.play_arrow),
                            label: Text(
                                '${context.tr('practiceStart')} (${openResults.length})'),
                            onPressed: () {
                              if (openResults.isEmpty) {
                                final locked = gate.lockedOnly(_results);
                                if (locked.isNotEmpty) {
                                  showLockedSheet(context,
                                      domainId: locked.first.categoryId);
                                }
                                return;
                              }
                              context.push('/quiz',
                                  extra: QuizConfig(
                                    title: '"$_query"',
                                    questions: List.of(openResults)..shuffle(),
                                    mode: QuizMode.practice,
                                    categoryId: 'search',
                                  ));
                            },
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: gap,
                            runSpacing: gap,
                            children: [
                              for (final q in _results)
                                SizedBox(
                                  width: cardWidth,
                                  child: Card(
                                    child: ListTile(
                                      title: Text(q.question,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          textDirection:
                                              directionFor(q.question)),
                                      subtitle: Text(
                                          localizedSource(
                                              q.source,
                                              Localizations.localeOf(context)
                                                  .languageCode),
                                          textDirection:
                                              directionFor(q.source),
                                          style: Theme.of(context)
                                              .textTheme
                                              .labelSmall),
                                      trailing: Icon(gate.isKnownLocked(q)
                                          ? Icons.lock_outline
                                          : Icons.chevron_right),
                                      onTap: () {
                                        if (gate.isKnownLocked(q)) {
                                          showLockedSheet(context,
                                              domainId: q.categoryId);
                                          return;
                                        }
                                        context.push('/quiz',
                                            extra: QuizConfig(
                                              title: '"$_query"',
                                              questions: [q],
                                              mode: QuizMode.practice,
                                              categoryId: 'search',
                                            ));
                                      },
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                )),
    );
  }
}
