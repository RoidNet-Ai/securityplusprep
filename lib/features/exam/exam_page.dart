import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/ui/page_body.dart';

import '../../core/billing/billing.dart';
import '../../core/l10n/digits.dart';
import '../../core/monetization/free_tier.dart';
import '../../core/state/app_state.dart';
import '../paywall/paywall_page.dart';
import '../../core/config/app_config.dart';
import '../../core/exam/full_mock.dart';
import '../../core/data/question_repository.dart';
import '../../core/l10n/plural.dart';
import '../../core/l10n/strings.dart';
import '../../core/models/question.dart';
import '../quiz/session.dart';

/// Exam simulator: timed sessions with no feedback until the end.
class ExamPage extends ConsumerWidget {
  const ExamPage({super.key});

  List<Question> _pick(List<Question> pool, int n) {
    final copy = List<Question>.of(pool)..shuffle();
    return copy.take(n).toList();
  }

  int _timeFor(int n) => n * AppConfig.examTimePerQuestionSec;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cats = ref.watch(categoriesProvider).value ?? const <QuizCategory>[];
    final allAsync = ref.watch(allQuestionsProvider);
    final all = allAsync.value ?? const <Question>[];
    final billing = ref.watch(billingProvider);
    final progress = ref.watch(progressProvider);
    // The free mock is drawn only from the free pool; Pro draws from the
    // whole bank. One free mock a day: after that the tap is the paywall.
    final gate = FreeTierGate(
      bank: all,
      pro: billing.pro,
      rewardedUnlocks: progress.rewardedUnlocks,
    );
    final open = gate.unlockedOnly(all);
    final mockBlocked =
        billing.gating && progress.mocksToday >= AppConfig.freeMocksPerDay;
    void startMock(QuizConfig config) {
      if (mockBlocked) {
        context.push('/paywall',
            extra: const PaywallArgs(source: PaywallSource.limit));
        return;
      }
      context.push('/quiz', extra: config);
    }

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('examTitle'))),
      body: PageBody(maxWidth: 1100, child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            context.tr('examSubtitle',
                {'pct': '${(AppConfig.passScore * 100).round()}'}),
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          if (all.isNotEmpty) ...[
            // The tile shows the paper that will actually be sat, not the
            // configured length: a bank that cannot fill the paper used to be
            // labelled with the target anyway, and that number is a promise
            // about what the student gets. The same paper is what the tap
            // starts, so the label cannot disagree with the run.
            Builder(builder: (context) {
              final paper = buildFullMock(categories: cats, all: open);
              return _ExamTile(
                title: context.tr('examFullMock'),
                count: paper.length,
                timeSec: AppConfig.debugExamClockSec ??
                    AppConfig.fullMockDurationSec,
                icon: Icons.workspace_premium_outlined,
                locked: mockBlocked,
                onTap: () {
                  if (paper.isEmpty) return;
                  startMock(QuizConfig(
                        title: context.tr('examFullMock'),
                        questions: paper,
                        mode: QuizMode.exam,
                        categoryId: 'fullmock',
                        timeLimitSec: AppConfig.debugExamClockSec ??
                            AppConfig.fullMockDurationSec,
                      ));
                },
              );
            }),
            Padding(
              padding: const EdgeInsets.only(left: 4, right: 4, bottom: 12),
              child: Text(
                context.tr('examFullMockNote'),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
          if (open.isNotEmpty)
            _ExamTile(
              title: context.tr('examAllMixed'),
              count: open.length < 50 ? open.length : 50,
              timeSec: _timeFor(open.length < 50 ? open.length : 50),
              icon: Icons.shuffle,
              locked: mockBlocked,
              onTap: () {
                final n = open.length < 50 ? open.length : 50;
                startMock(QuizConfig(
                  title: context.tr('examAllMixed'),
                  questions: _pick(open, n),
                  mode: QuizMode.exam,
                  categoryId: 'mixed',
                  timeLimitSec: _timeFor(n),
                ));
              },
            ),
          for (final c in cats)
            _CategoryExamTile(
              category: c,
              pick: _pick,
              timeFor: _timeFor,
              mockBlocked: mockBlocked,
              onStart: startMock,
            ),
        ],
      )),
    );
  }
}

class _CategoryExamTile extends ConsumerWidget {
  const _CategoryExamTile({
    required this.category,
    required this.pick,
    required this.timeFor,
    required this.mockBlocked,
    required this.onStart,
  });
  final QuizCategory category;
  final List<Question> Function(List<Question>, int) pick;
  final int Function(int) timeFor;
  final bool mockBlocked;
  final void Function(QuizConfig) onStart;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final questions =
        ref.watch(categoryQuestionsProvider(category.id)).value ?? const [];
    if (questions.isEmpty) return const SizedBox.shrink();
    // A per-domain paper is a mock too: free pool only, same daily limit.
    final gate = FreeTierGate.forDomain(
      domainQuestions: questions,
      pro: ref.watch(billingProvider).pro,
      rewardedUnlocks: ref.watch(progressProvider).rewardedUnlocks,
    );
    final open = gate.unlockedOnly(questions);
    final n = open.length < 20 ? open.length : 20;
    return _ExamTile(
      title: context.cat(category.id, category.title),
      count: n,
      timeSec: timeFor(n),
      icon: Icons.assignment_outlined,
      locked: mockBlocked,
      onTap: () => onStart(QuizConfig(
        title:
            '${context.cat(category.id, context.cat(category.id, category.title))} ${context.tr('examSuffix')}',
        questions: pick(open, n),
        mode: QuizMode.exam,
        categoryId: category.id,
        timeLimitSec: timeFor(n),
      )),
    );
  }
}

class _ExamTile extends StatelessWidget {
  const _ExamTile({
    required this.title,
    required this.count,
    required this.timeSec,
    required this.icon,
    required this.onTap,
    this.locked = false,
  });
  final String title;
  final int count;
  final int timeSec;
  final IconData icon;
  final VoidCallback onTap;

  /// Today's free mock is used: the tile shows a lock and taps to the
  /// paywall instead of starting another paper.
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    final countStr = context.tr('examQuestions', {
      'q': countPhrase(count, countQuestions, lang),
    });
    final minStr = context.tr('examMinutes', {
      'q': countPhrase((timeSec / 60).round(), countMinutes, lang),
    });
    return Card(
      child: ListTile(
        leading:
            Icon(icon, color: Theme.of(context).colorScheme.primary),
        title: Text(title),
        subtitle: Text(localizeDigits('$countStr  ·  $minStr',
            Localizations.localeOf(context).languageCode)),
        trailing: Icon(locked ? Icons.lock_outline : Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
