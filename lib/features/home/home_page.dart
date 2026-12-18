import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/ads/rewarded_ad.dart';
import '../../core/billing/billing.dart';
import '../../core/config/app_config.dart';
import '../../core/l10n/digits.dart';
import '../../core/monetization/free_tier.dart';
import '../paywall/locked_sheet.dart';
import '../../core/data/question_repository.dart';
import '../../core/l10n/plural.dart';
import '../../core/l10n/strings.dart';
import '../../core/models/question.dart';
import '../../core/state/app_state.dart';
import '../quiz/session.dart';

/// Mastery of a domain: share of its questions answered correctly at least
/// once. Honest and simple; accuracy is shown elsewhere (stats).
({int mastered, int total}) _mastery(
    List<Question> questions, ProgressData progress) {
  var m = 0;
  for (final q in questions) {
    if ((progress.correct[q.id] ?? 0) > 0) m++;
  }
  return (mastered: m, total: questions.length);
}

/// The gate for one domain's bank-ordered questions, from live billing
/// and progress state.
FreeTierGate _gateFor(WidgetRef ref, List<Question> domainQuestions) =>
    FreeTierGate.forDomain(
      domainQuestions: domainQuestions,
      pro: ref.watch(billingProvider).pro,
      rewardedUnlocks: ref.watch(progressProvider).rewardedUnlocks,
    );

void _startDrill(
    BuildContext context, WidgetRef ref, QuizCategory c, List<Question> qs) {
  // Home drill is gated like every entry: free users drill the open
  // questions of the domain, never the locked ones.
  final gate = FreeTierGate.forDomain(
    domainQuestions: qs,
    pro: ref.read(billingProvider).pro,
    rewardedUnlocks: ref.read(progressProvider).rewardedUnlocks,
  );
  final open = gate.unlockedOnly(qs);
  if (open.isEmpty) {
    showLockedSheet(context, domainId: c.id);
    return;
  }
  ref.read(progressProvider.notifier).setLastCategory(c.id);
  context.push(
    '/quiz',
    extra: QuizConfig(
      title: context.cat(c.id, c.title),
      questions: List.of(open)..shuffle(),
      mode: QuizMode.practice,
      categoryId: c.id,
    ),
  );
}

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cats = ref.watch(categoriesProvider).value ?? const <QuizCategory>[];
    final allAsync = ref.watch(allQuestionsProvider);
    final all = allAsync.value ?? const <Question>[];
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('appName')),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            tooltip: context.tr('homeQuickSearch'),
            onPressed: () => context.push('/search'),
          ),
          IconButton(
            icon: const Icon(Icons.bar_chart),
            tooltip: context.tr('statsTitle'),
            onPressed: () => context.push('/stats'),
          ),
        ],
      ),
      body: LayoutBuilder(builder: (context, box) {
        final wide = box.maxWidth >= 720;
        final top = <Widget>[
          _WeakDomainCard(cats: cats, all: all),
          const SizedBox(height: 12),
          // Rewarded entry, visible before the free quota is used up:
          // watching one video opens 10 more questions in a domain.
          if (cats.isNotEmpty) _RewardedCard(domainId: cats.first.id),
          const SizedBox(height: 20),
        ];
        final domains = <Widget>[
          Text(context.tr('homeStepPick').toUpperCase(),
              style: theme.textTheme.labelSmall
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          const SizedBox(height: 6),
          _TableHeader(),
          for (final c in cats) _DomainRow(category: c),
          Divider(color: theme.colorScheme.outline),
          const SizedBox(height: 20),
        ];
        final more = <Widget>[
          // One thing after the domain list, not three. The exam simulator and the
          // missed questions list are both bottom-navigation destinations on this
          // same screen, so those two buttons offered a second way to two places the
          // user is already standing in front of. Question of the day is the only
          // one with no other way in. Same change as the sibling app.
          _MoreButton(
            icon: Icons.wb_sunny_outlined,
            label: context.tr('homeQuickDaily'),
            onTap: () {
              if (all.isEmpty) return;
              // Same question all day, drawn from the pool this user can
              // open: a locked question is never the question of the day.
              final gate = FreeTierGate(
                bank: all,
                pro: ref.read(billingProvider).pro,
                rewardedUnlocks:
                    ref.read(progressProvider).rewardedUnlocks,
              );
              final pool = gate.unlockedOnly(all);
              if (pool.isEmpty) return;
              final now = DateTime.now();
              final day = DateTime(now.year, now.month, now.day)
                      .millisecondsSinceEpoch ~/
                  86400000;
              final q = pool[(day * 7919) % pool.length];
              context.push('/quiz',
                  extra: QuizConfig(
                    title: context.tr('homeQuickDaily'),
                    questions: [q],
                    mode: QuizMode.practice,
                    categoryId: 'daily',
                  ));
            },
          ),
        ];
        if (!wide) {
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [...top, ...domains, ...more],
          );
        }
        // A tablet has the width for two columns: what to do next on one
        // side, the whole domain table on the other, instead of one long
        // phone column with dead space either side.
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 5,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 24, 12, 24),
                children: [...top, ...more],
              ),
            ),
            Expanded(
              flex: 6,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 24, 24, 24),
                children: domains,
              ),
            ),
          ],
        );
      }),
    );
  }
}

/// The only large element on the home screen: the domain to work on next.
/// The weakest practised domain, or the least mastered one before any
/// practice. One button, one decision.
class _WeakDomainCard extends ConsumerWidget {
  const _WeakDomainCard({required this.cats, required this.all});
  final List<QuizCategory> cats;
  final List<Question> all;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (cats.isEmpty) return const SizedBox.shrink();
    final progress = ref.watch(progressProvider);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final byCat = {for (final q in all) q.id: q.categoryId};
    final weakId =
        weakestCategoryId(progress.attempts, progress.correct, byCat);
    QuizCategory? pick;
    if (weakId != null) {
      pick = cats.where((c) => c.id == weakId).firstOrNull;
    }
    final practised = pick != null;
    if (pick == null) {
      // Nothing practised yet: lead with the least mastered domain.
      double best = 2;
      for (final c in cats) {
        final qs = all.where((q) => q.categoryId == c.id).toList();
        if (qs.isEmpty) continue;
        final m = _mastery(qs, progress);
        final r = m.mastered / m.total;
        if (r < best) {
          best = r;
          pick = c;
        }
      }
    }
    if (pick == null) return const SizedBox.shrink();
    final chosen = pick;
    final qs = all.where((q) => q.categoryId == chosen.id).toList();
    final gate = _gateFor(ref, qs);
    final tallies = categoryTallies(progress.attempts, progress.correct, byCat);
    final t = tallies[chosen.id] ?? (0, 0);
    final pct = t.$1 == 0 ? 0 : (t.$2 / t.$1 * 100).round();
    final m = _mastery(qs, progress);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(3),
        onTap: qs.isEmpty ? null : () => _startDrill(context, ref, chosen, qs),
        child: Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(3),
        border: Border.all(color: scheme.outline),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 5, color: scheme.primary),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                        context
                            .tr(practised ? 'weakestTitle' : 'homeStartHere')
                            .toUpperCase(),
                        style: theme.textTheme.labelSmall
                            ?.copyWith(color: scheme.primary)),
                    const SizedBox(height: 8),
                    Text(context.cat(chosen.id, chosen.title),
                        style: theme.textTheme.headlineSmall),
                    const SizedBox(height: 8),
                    Text(
                      practised
                          ? context.tr('weakestAccuracy', {'pct': '$pct'})
                          : context.tr('questionsCount', {
                              'q': countPhrase(m.total, countQuestions,
                                  Localizations.localeOf(context).languageCode),
                            }),
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                    if (gate.lockedCount(chosen.id) > 0) ...[
                      const SizedBox(height: 4),
                      Text(
                        context.tr('freeLockedCounts', {
                          'free':
                              '${gate.unlockedCount(chosen.id)}',
                          'locked':
                              '${gate.lockedCount(chosen.id)}',
                        }),
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ],
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: qs.isEmpty
                          ? null
                          : () => _startDrill(context, ref, chosen, qs),
                      child: Text(context.tr('homeDrill')),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
        ),
      ),
    );
  }
}

class _TableHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.labelSmall
        ?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: theme.colorScheme.outline),
          bottom: BorderSide(color: theme.colorScheme.outline),
        ),
      ),
      child: Row(
        children: [
          Expanded(
              flex: 5,
              child: Text(context.tr('homeColDomain').toUpperCase(),
                  style: style)),
          Expanded(
              flex: 4,
              child: Text(context.tr('homeColMastery').toUpperCase(),
                  style: style)),
          SizedBox(
              width: 44,
              child: Text(
                  localizeDigits('%', Localizations.localeOf(context).languageCode),
                  textAlign: TextAlign.end,
                  style: style)),
        ],
      ),
    );
  }
}

/// One compact table row per domain: name and size, a thin mastery bar,
/// and the percent mastered.
class _DomainRow extends ConsumerWidget {
  const _DomainRow({required this.category});
  final QuizCategory category;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final qs =
        ref.watch(categoryQuestionsProvider(category.id)).value ?? const [];
    final progress = ref.watch(progressProvider);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final empty = qs.isEmpty;
    final gate = _gateFor(ref, qs);
    final m = _mastery(qs, progress);
    final ratio = m.total == 0 ? 0.0 : m.mastered / m.total;
    final pct = (ratio * 100).round();

    return InkWell(
      onTap: empty ? null : () => _startDrill(context, ref, category, qs),
      child: Container(
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: scheme.outlineVariant)),
        ),
        child: Row(
          children: [
            Expanded(
              flex: 5,
              child: Padding(
                padding: const EdgeInsetsDirectional.only(end: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.cat(category.id, category.title),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall),
                    const SizedBox(height: 2),
                    Text(
                        empty
                            ? context.tr('comingSoon')
                            : gate.lockedCount(category.id) > 0
                                ? '${context.tr('questionsCount', {
                                    'q': countPhrase(qs.length, countQuestions,
                                        Localizations.localeOf(context)
                                            .languageCode),
                                  })} · ${context.tr('freeLockedCounts', {
                                    'free':
                                        '${gate.unlockedCount(category.id)}',
                                    'locked':
                                        '${gate.lockedCount(category.id)}',
                                  })}'
                                : context.tr('questionsCount', {
                                    'q': countPhrase(qs.length, countQuestions,
                                        Localizations.localeOf(context)
                                            .languageCode),
                                  }),
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: scheme.onSurfaceVariant)),
                  ],
                ),
              ),
            ),
            Expanded(
              flex: 4,
              child: Container(
                height: 6,
                color: scheme.outlineVariant,
                alignment: AlignmentDirectional.centerStart,
                child: FractionallySizedBox(
                  widthFactor: ratio.clamp(0.0, 1.0),
                  child: Container(color: scheme.primary),
                ),
              ),
            ),
            if (!empty && gate.lockedCount(category.id) > 0)
              IconButton(
                icon: const Icon(Icons.lock_outline, size: 18),
                tooltip: context.tr('lockedTitle'),
                onPressed: () =>
                    showLockedSheet(context, domainId: category.id),
              ),
            SizedBox(
              width: 44,
              child: Text(localizeDigits('$pct%', Localizations.localeOf(context).languageCode),
                  textAlign: TextAlign.end,
                  style: theme.textTheme.titleSmall?.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()])),
            ),
          ],
        ),
      ),
    );
  }
}

class _MoreButton extends StatelessWidget {
  const _MoreButton(
      {required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // Fixed height so a two-line label never makes one button taller than
    // the two beside it.
    return SizedBox(
      height: 76,
      child: OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        minimumSize: const Size(0, 76),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 20),
          const SizedBox(height: 4),
          Text(label,
              textAlign: TextAlign.center,
              maxLines: 2,
              style: Theme.of(context).textTheme.labelSmall),
        ],
      ),
      ),
    );
  }
}


/// Visible rewarded-ad entry on Home (not only after a locked tap):
/// one video opens [AppConfig.rewardedUnlockCount] more questions in
/// the first domain. Hidden for subscribers.
class _RewardedCard extends ConsumerStatefulWidget {
  const _RewardedCard({required this.domainId});
  final String domainId;

  @override
  ConsumerState<_RewardedCard> createState() => _RewardedCardState();
}

class _RewardedCardState extends ConsumerState<_RewardedCard> {
  bool _watching = false;

  Future<void> _watch() async {
    if (_watching) return;
    setState(() => _watching = true);
    final earned = await ref.read(rewardedAdRunnerProvider)();
    if (!mounted) return;
    if (earned) {
      await ref
          .read(progressProvider.notifier)
          .addRewardedUnlock(widget.domainId, AppConfig.rewardedUnlockCount);
    }
    if (!mounted) return;
    setState(() => _watching = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          earned
              ? context.tr('adRewardEarned',
                  {'n': '${AppConfig.rewardedUnlockCount}'})
              : context.tr('adUnavailable'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (ref.watch(billingProvider).pro) return const SizedBox.shrink();
    return Card(
      child: ListTile(
        leading: const Icon(Icons.ondemand_video_outlined),
        title: Text(context.tr('watchAdUnlock',
            {'n': '${AppConfig.rewardedUnlockCount}'})),
        trailing: _watching
            ? const SizedBox(
                width: 20, height: 20, child: CircularProgressIndicator())
            : const Icon(Icons.play_circle_outline),
        onTap: _watching ? null : _watch,
      ),
    );
  }
}
