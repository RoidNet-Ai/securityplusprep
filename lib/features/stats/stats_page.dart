import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/ui/page_body.dart';

import '../../core/l10n/digits.dart';
import '../../core/data/question_repository.dart';
import '../../core/l10n/strings.dart';
import '../../core/models/question.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';

class StatsPage extends ConsumerWidget {
  const StatsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(progressProvider);
    final cats = ref.watch(categoriesProvider).value ?? const <QuizCategory>[];
    final all = ref.watch(allQuestionsProvider).value ?? const <Question>[];

    String catTitle(String id) {
      for (final c in cats) {
        if (c.id == id) return context.cat(c.id, c.title);
      }
      // A stored record can carry a scope id with no category ('all',
      // 'mixed', a removed id). Never show the raw id on screen.
      return context.tr('examAllMixed');
    }

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('statsTitle'))),
      body: PageBody(maxWidth: 1100, child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  label: context.tr('statsAnswered'),
                  value: localizeDigits(
                      '${_thousands(progress.answeredCount)}/${_thousands(all.length)}',
                      Localizations.localeOf(context).languageCode),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _StatCard(
                  label: context.tr('statsAccuracy'),
                  value: progress.totalAttempts == 0
                      ? '-'
                      : localizeDigits('${(progress.accuracy * 100).round()}%',
                          Localizations.localeOf(context).languageCode),
                ),
              ),
            ],
          ),
          if (progress.totalAttempts == 0) ...[
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.tr('statsNoAnswers'),
                        style: Theme.of(context).textTheme.bodyMedium),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => context.go('/practice'),
                      child: Text(context.tr('practiceStart')),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          Text(context.tr('statsByCategory'),
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final c in cats)
            _CategoryStatTile(category: c, progress: progress),
          const SizedBox(height: 16),
          Text(context.tr('statsExams'),
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          if (progress.exams.isEmpty)
            Text(context.tr('statsNoExams')),
          for (final e in progress.exams.reversed.take(20))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              // no-tap-ok: a past exam is a record; the numbers are all of it.
              child: ListTile(
                leading: Icon(
                  e.passed ? Icons.check_circle : Icons.cancel,
                  color: e.passed ? AppColors.correct(context) : AppColors.wrong(context),
                ),
                title: Text(e.categoryId == 'mixed' || e.categoryId == 'all'
                    ? context.tr('examAllMixed')
                    : e.categoryId == 'challenge'
                        ? context.tr('smartChallenge')
                        : catTitle(e.categoryId)),
                subtitle: Text(e.dateIso.substring(0, 10)),
                trailing: Text(localizeDigits(
                    '${e.correct}/${e.total}  ·  ${context.tr(e.passed ? 'statsPassed' : 'statsFailed')}',
                    Localizations.localeOf(context).languageCode)),
              ),
            ),
        ],
      )),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(value, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 4),
            Text(label, style: Theme.of(context).textTheme.labelMedium),
          ],
        ),
      ),
    );
  }
}

class _CategoryStatTile extends ConsumerWidget {
  const _CategoryStatTile({required this.category, required this.progress});
  final QuizCategory category;
  final ProgressData progress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final questions =
        ref.watch(categoryQuestionsProvider(category.id)).value ?? const [];
    if (questions.isEmpty) return const SizedBox.shrink();
    var attempts = 0;
    var correct = 0;
    for (final q in questions) {
      attempts += progress.attempts[q.id] ?? 0;
      correct += progress.correct[q.id] ?? 0;
    }
    final acc = attempts == 0 ? 0.0 : correct / attempts;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(context.cat(category.id, category.title))),
                Text(localizeDigits(
                    attempts == 0 ? '-' : '${(acc * 100).round()}%',
                    Localizations.localeOf(context).languageCode)),
              ],
            ),
            // An empty track for a category nobody has touched is noise: the
            // dash above already says there is nothing to show yet.
            if (attempts > 0) ...[
              const SizedBox(height: 6),
              LinearProgressIndicator(
                value: acc,
                minHeight: 6,
                borderRadius: BorderRadius.circular(3),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Counts read as 2,328, not 2328: the store art prints 2,300+ and the screens
/// next to it used to print the bare number, which reads as a different figure.
String _thousands(int value) => NumberFormat.decimalPattern('en').format(value);
