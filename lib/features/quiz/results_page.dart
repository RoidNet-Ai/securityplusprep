import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/ui/page_body.dart';

import '../../core/ads/fullscreen_ads.dart';
import '../../core/billing/billing.dart';
import '../../core/config/app_config.dart';
import '../../core/data/question_repository.dart';
import '../../core/monetization/free_tier.dart';
import '../../core/state/app_state.dart';
import '../../core/l10n/strings.dart';
import '../../core/l10n/source_text.dart';
import '../../core/l10n/explanation_text.dart';
import '../../core/l10n/plural.dart';
import '../../core/theme/app_theme.dart';
import '../paywall/locked_sheet.dart';
import 'session.dart';

class ResultsPage extends ConsumerWidget {
  const ResultsPage({super.key, required this.outcome});
  final QuizOutcome outcome;

  /// The elapsed time as words, not as a code-built "1m 35s".
  ///
  /// The old helper produced Latin units, and a translated string cannot fix
  /// them: tr() converts the digits of what it is handed, but it cannot read
  /// "m" and "s" as words to translate, so an Arabic card carried Latin
  /// units under an Arabic label. The app already counts nouns with
  /// [countPhrase], which knows the Arabic forms for one, two, few and many,
  /// so the duration is built the same way every other count is.
  String _duration(int sec, String lang) {
    final minutes = sec ~/ 60;
    final seconds = sec % 60;
    final parts = <String>[
      if (minutes > 0) countPhrase(minutes, countMinutes, lang),
      if (seconds > 0 || minutes == 0) countPhrase(seconds, countSeconds, lang),
    ];
    return parts.join(lang == 'ar' ? ' و' : ' ');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final total = outcome.config.questions.length;
    final correct = outcome.correctCount;
    final pct = total == 0 ? 0 : (correct / total * 100).round();
    final passed = correct >= (total * AppConfig.passScore).ceil();
    final isExam = outcome.config.mode == QuizMode.exam;
    final billing = ref.watch(billingProvider);
    final progress = ref.watch(progressProvider);
    final bank = ref.watch(allQuestionsProvider).value ?? const [];

    return Scaffold(
      appBar: AppBar(
        title: Text(outcome.config.title),
        automaticallyImplyLeading: false,
      ),
      body: PageBody(maxWidth: 1100, child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Icon(
                    passed ? Icons.emoji_events : Icons.refresh,
                    size: 56,
                    color: passed ? AppColors.correct(context) : AppColors.warning(context),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isExam
                        ? context.tr(
                            passed ? 'resultsPassed' : 'resultsFailed')
                        : context.tr('resultsScore',
                            {'correct': '$correct', 'total': '$total'}),
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${context.tr('resultsPct', {'pct': '$pct'})}  ·  ${context.tr('resultsScore', {'correct': '$correct', 'total': '$total'})}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(context.tr('resultsTime', {
                    'time': _duration(
                        outcome.secondsUsed,
                        Localizations.localeOf(context).languageCode),
                  })),
                  const SizedBox(height: 12),
                  LinearProgressIndicator(
                    value: total == 0 ? 0 : correct / total,
                    minHeight: 10,
                    borderRadius: BorderRadius.circular(5),
                    color: passed ? AppColors.correct(context) : AppColors.wrong(context),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () {
              // Natural break: the paper is done and the user is leaving
              // the results. Frequency-capped inside; a subscriber and a
              // first-minute run never see it.
              FullScreenAds.maybeShowInterstitial();
              context.go('/home');
            },
            child: Text(context.tr('resultsBackHome')),
          ),
          const SizedBox(height: 16),
          if (outcome.missedIndexes.isNotEmpty) ...[
            Text(context.tr('resultsReview'),
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            for (final i in outcome.missedIndexes)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(outcome.config.questions[i].question,
                          style: Theme.of(context).textTheme.titleSmall),
                      const SizedBox(height: 8),
                      // The marks are icons, not characters. A tick written as
                      // text came from no face the app ships, so it drew in
                      // whatever the device had or as a box; test/
                      // glyph_coverage_test.dart now fails on exactly that.
                      if (outcome.config.questions[i].type == 'mcq')
                        _MarkedAnswer(
                          icon: Icons.close,
                          color: AppColors.wrong(context),
                          // no-digit-ok: question text, not a count.
                          text: outcome.config.questions[i]
                              .choices[(outcome.answers[i] ?? const [0]).first],
                        ),
                      _MarkedAnswer(
                        icon: Icons.check,
                        color: AppColors.correct(context),
                        // no-digit-ok: question text, not a count.
                        text: outcome.config.questions[i].correctAnswerText,
                      ),
                      const SizedBox(height: 6),
                      ExplanationText(outcome.config.questions[i],
                          style: Theme.of(context).textTheme.bodySmall),
                      const SizedBox(height: 6),
                      Text(
                        '${context.tr('sourceLabel')}: ${localizedSource(outcome.config.questions[i].source, Localizations.localeOf(context).languageCode)}',
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 12),
            Builder(builder: (context) {
              // Retry is gated like every other entry: only questions the
              // free tier (or Pro) opens can be retried; locked misses
              // open the locked sheet instead of the quiz.
              final gate = FreeTierGate(
                bank: bank,
                pro: billing.pro,
                rewardedUnlocks: progress.rewardedUnlocks,
              );
              final missed = [
                for (final i in outcome.missedIndexes)
                  outcome.config.questions[i]
              ];
              final open = gate.unlockedOnly(missed);
              final locked = gate.lockedOnly(missed);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  OutlinedButton.icon(
                    icon: const Icon(Icons.replay),
                    label: Text(context.tr('resultsRetryMissed')),
                    onPressed: () {
                      if (open.isEmpty) {
                        showLockedSheet(context,
                            domainId: locked.isEmpty
                                ? null
                                : locked.first.categoryId);
                        return;
                      }
                      context.pushReplacement('/quiz',
                          extra: QuizConfig(
                            title: outcome.config.title,
                            questions: List.of(open)..shuffle(),
                            mode: QuizMode.practice,
                            categoryId: outcome.config.categoryId,
                          ));
                    },
                  ),
                  if (locked.isNotEmpty && !billing.pro)
                    TextButton.icon(
                      icon: const Icon(Icons.lock_outline),
                      label: Text(context.tr('lockedCount',
                          {'locked': '${locked.length}'})),
                      onPressed: () => showLockedSheet(context,
                          domainId: locked.first.categoryId),
                    ),
                ],
              );
            }),
          ],
        ],
      )),
    );
  }
}

/// One answer line on the results card: a Material icon in the right/wrong
/// colour, then the answer text. The icon keeps the colour the whole line used
/// to carry and the text keeps the line's own colour, so the marks stay
/// distinguishable in either direction and in either script.
class _MarkedAnswer extends StatelessWidget {
  const _MarkedAnswer({
    required this.icon,
    required this.color,
    required this.text,
  });

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 6),
          Expanded(
            child: Text(text, style: TextStyle(color: color)),
          ),
        ],
      ),
    );
  }
}
