import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/ui/page_body.dart';

import '../../core/billing/billing.dart';
import '../../core/data/question_repository.dart';
import '../../core/monetization/free_tier.dart';
import '../paywall/locked_sheet.dart';
import '../../core/l10n/direction.dart';
import '../../core/l10n/digits.dart';
import '../../core/l10n/strings.dart';
import '../../core/l10n/source_text.dart';
import '../../core/models/question.dart';
import '../../core/state/app_state.dart';
import '../quiz/session.dart';

/// Missed-question queue (spaced repetition lite) and bookmarks.
class ReviewPage extends ConsumerWidget {
  const ReviewPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(progressProvider);
    final all = ref.watch(allQuestionsProvider).value ?? const <Question>[];
    final missed =
        all.where((q) => progress.missed.contains(q.id)).toList();
    final bookmarked =
        all.where((q) => progress.bookmarks.contains(q.id)).toList();

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(context.tr('tabReview')),
          bottom: TabBar(tabs: [
            Tab(
                text: localizeDigits(
                    '${context.tr('reviewMissed')} (${missed.length})',
                    Localizations.localeOf(context).languageCode)),
            Tab(
                text: localizeDigits(
                    '${context.tr('reviewBookmarks')} (${bookmarked.length})',
                    Localizations.localeOf(context).languageCode)),
          ]),
        ),
        body: PageBody(maxWidth: 1100, child: TabBarView(children: [
          _QuestionList(
            questions: missed,
            emptyText: context.tr('reviewEmptyMissed'),
            footnote: context.tr('reviewCleared'),
          ),
          _QuestionList(
            questions: bookmarked,
            emptyText: context.tr('reviewEmptyBookmarks'),
          ),
        ])),
      ),
    );
  }
}

class _QuestionList extends ConsumerWidget {
  const _QuestionList(
      {required this.questions, required this.emptyText, this.footnote});
  final List<Question> questions;
  final String emptyText;
  final String? footnote;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Missed and bookmarked lists are gated like every entry: locked
    // rows show a lock and open the locked sheet; only open rows start.
    final all = ref.watch(allQuestionsProvider).value ?? const <Question>[];
    final gate = FreeTierGate(
      bank: all,
      pro: ref.watch(billingProvider).pro,
      rewardedUnlocks: ref.watch(progressProvider).rewardedUnlocks,
    );
    final open = gate.unlockedOnly(questions);
    if (questions.isEmpty) {
      // An empty tab with nothing to do is a dead end: offer the way to fill it.
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(emptyText, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                icon: const Icon(Icons.play_arrow),
                label: Text(context.tr('practiceStart')),
                onPressed: () => context.go('/practice'),
              ),
            ],
          ),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        FilledButton.icon(
          icon: const Icon(Icons.play_arrow),
          label: Text(context.tr('practiceStart')),
          onPressed: () {
            if (open.isEmpty) {
              final locked = gate.lockedOnly(questions);
              if (locked.isNotEmpty) {
                showLockedSheet(context,
                    domainId: locked.first.categoryId);
              }
              return;
            }
            context.push('/quiz',
                extra: QuizConfig(
                  title: context.tr('tabReview'),
                  questions: List.of(open)..shuffle(),
                  mode: QuizMode.practice,
                  categoryId: 'review',
                ));
          },
        ),
        const SizedBox(height: 12),
        for (final q in questions)
          Card(
            child: ListTile(
              title: Text(q.question,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textDirection: directionFor(q.question)),
              subtitle: Text(
                  localizedSource(
                      q.source, Localizations.localeOf(context).languageCode),
                  textDirection: directionFor(q.source),
                  style: Theme.of(context).textTheme.labelSmall),
              trailing: gate.isKnownLocked(q)
                  ? const Icon(Icons.lock_outline)
                  : IconButton(
                      tooltip: context.tr('bookmarkRemove'),
                      icon: const Icon(Icons.bookmark_remove_outlined),
                      onPressed: () => ref
                          .read(progressProvider.notifier)
                          .toggleBookmark(q.id),
                    ),
              onTap: () {
                if (gate.isKnownLocked(q)) {
                  showLockedSheet(context, domainId: q.categoryId);
                  return;
                }
                context.push('/quiz',
                    extra: QuizConfig(
                      title: context.tr('tabReview'),
                      questions: [q],
                      mode: QuizMode.practice,
                      categoryId: 'review',
                    ));
              },
            ),
          ),
        if (footnote != null) ...[
          const SizedBox(height: 12),
          Text(footnote!,
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center),
        ],
      ],
    );
  }
}
