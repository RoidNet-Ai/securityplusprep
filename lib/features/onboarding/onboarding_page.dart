import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/digits.dart';
import '../../core/l10n/plural.dart';
import '../../core/config/app_config.dart';
import '../../core/data/question_repository.dart';
import '../../core/l10n/strings.dart';
import '../../core/models/question.dart';
import '../../core/state/app_state.dart';

/// Four short steps: welcome and language, license class, test date, daily
/// goal with a plan preview. The paywall follows right after the disclaimer.
class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({super.key});

  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage> {
  int _step = 0;
  final String _klass = 'A';
  final Set<String> _endorsements = {};
  String _window = 'month';
  int _goal = AppConfig.defaultDailyGoal;

  static const _options = <String, String>{
    'd1': 'General concepts',
    'd2': 'Threats & attacks',
    'd3': 'Architecture',
    'd4': 'Operations',
    'd5': 'Program management',
  };

  static const _steps = 4;

  Future<void> _finish() async {
    final n = ref.read(progressProvider.notifier);
    await n.completeOnboarding(_klass, _endorsements);
    await n.setTestWindow(_window);
    await n.setDailyGoal(_goal);
    if (mounted) context.go('/disclaimer');
  }

  @override
  Widget build(BuildContext context) {
    final body = switch (_step) {
      0 => _welcome(context),
      1 => _classStep(context),
      2 => _dateStep(context),
      _ => _goalStep(context),
    };
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: LinearProgressIndicator(value: (_step + 1) / _steps),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [body],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: Row(
                children: [
                  if (_step > 0)
                    TextButton(
                      onPressed: () => setState(() => _step--),
                      child: Text(context.tr('back')),
                    ),
                  const Spacer(),
                  FilledButton(
                    onPressed: () {
                      if (_step < _steps - 1) {
                        setState(() => _step++);
                      } else {
                        _finish();
                      }
                    },
                    child: Text(_step < _steps - 1
                        ? context.tr('continue')
                        : context.tr('onboardingDone')),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _welcome(BuildContext context) {
    final theme = Theme.of(context);
    final progress = ref.watch(progressProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        // A shield, not the truck icon left over from another app's template.
        Icon(Icons.shield_outlined, size: 56, color: theme.colorScheme.primary),
        const SizedBox(height: 16),
        Text(context.tr('welcomeTitle'), style: theme.textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text(context.tr('welcomeSub'), style: theme.textTheme.bodyMedium),
        // The shell is translated; the content is not. Say so here, on the
        // first screen a new user sees, instead of only above the quiz.
        if (Localizations.localeOf(context).languageCode != 'en')
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(children: [
                Icon(Icons.translate,
                    size: 20, color: theme.colorScheme.primary),
                const SizedBox(width: 10),
                Expanded(
                    child: Text(context.tr('questionsEnglishNote'),
                        style: theme.textTheme.bodySmall)),
              ]),
            ),
          ),

        const SizedBox(height: 16),
        for (final k in ['welcomeB1', 'welcomeB2', 'welcomeB3'])
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(children: [
              Icon(Icons.check_circle,
                  size: 20, color: theme.colorScheme.primary),
              const SizedBox(width: 10),
              Expanded(child: Text(context.tr(k))),
            ]),
          ),
        const SizedBox(height: 20),
        Text(context.tr('settingsLanguage'),
            style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        // Two even rows, so a long label such as العربية never drops alone
        // onto a ragged third line.
        LayoutBuilder(
          builder: (context, box) {
            final w = (box.maxWidth - 8) / 2;
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (code, label) in [
                  ('system', context.tr('langSystem')),
                  ('en', 'English'),
                  ('es', 'Español'),
                  ('ar', 'العربية'),
                ])
                  SizedBox(
                    width: w,
                    child: ChoiceChip(
                      label: SizedBox(
                        width: w - 40,
                        child: Text(label, maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                      ),
                      selected: progress.localeCode == code,
                      onSelected: (_) =>
                          ref.read(progressProvider.notifier).setLocale(code),
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 8),
        Text(context.tr('translatedNote'), style: theme.textTheme.bodySmall),
      ],
    );
  }

  Widget _classStep(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.tr('onboardingTitle'), style: theme.textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text(context.tr('onboardingSubtitle'),
            style: theme.textTheme.bodyMedium),
        const SizedBox(height: 20),
        Text(context.tr('onboardingEndorsements'),
            style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final e in _options.entries.where((e) =>
                (ref.watch(categoriesProvider).value ?? const <QuizCategory>[])
                    .any((c) => c.id == e.key)))
              FilterChip(
                label: Text(context.cat(e.key, e.value)),
                selected: _endorsements.contains(e.key),
                onSelected: (sel) => setState(() =>
                    sel ? _endorsements.add(e.key) : _endorsements.remove(e.key)),
              ),
          ],
        ),
      ],
    );
  }

  Widget _dateStep(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.tr('dateTitle'), style: theme.textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text(context.tr('dateSub'), style: theme.textTheme.bodyMedium),
        const SizedBox(height: 16),
        RadioGroup<String>(
          groupValue: _window,
          onChanged: (v) => setState(() => _window = v ?? 'month'),
          child: Column(
            children: [
              for (final w in ['soon', 'month', 'later', 'none'])
                Card(
                  child: RadioListTile<String>(
                    value: w,
                    title: Text(context.tr('date_$w')),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _goalStep(BuildContext context) {
    final theme = Theme.of(context);
    final total = ref.watch(allQuestionsProvider).value?.length ?? 0;
    final days = total == 0 ? 0 : (total / _goal).ceil();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.tr('goalTitle'), style: theme.textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text(context.tr('goalSub'), style: theme.textTheme.bodyMedium),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          children: [
            for (final n in AppConfig.dailyGoalOptions)
              ChoiceChip(
                label: Text(localizeDigits('$n', Localizations.localeOf(context).languageCode)),
                selected: _goal == n,
                onSelected: (_) => setState(() => _goal = n),
              ),
          ],
        ),
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              // Two counts in one sentence: each arrives already inflected,
              // so the noun matches the number in Arabic.
              context.tr('goalPlan', {
                'n': '$_goal',
                'total': '$total',
                'days': '$days',
                'q': countPhrase(
                    _goal, countQuestions, Localizations.localeOf(context).languageCode),
                'd': countPhrase(
                    days, countDays, Localizations.localeOf(context).languageCode),
              }),
              style: theme.textTheme.titleMedium,
            ),
          ),
        ),
      ],
    );
  }
}
