import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/ui/page_body.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/l10n/digits.dart';
import '../../core/l10n/direction.dart';
import '../../core/config/app_config.dart';
import '../../core/data/question_repository.dart';
import '../../core/monetization/free_tier.dart';
import '../../core/l10n/strings.dart';
import '../../core/l10n/source_text.dart';
import '../../core/models/question.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/exam_content.dart';
import '../../core/billing/billing.dart';
import '../../core/l10n/explanation_text.dart';
import '../../core/tts/read_aloud.dart';
import '../paywall/paywall_page.dart';
import 'session.dart';

class QuizPage extends ConsumerStatefulWidget {
  const QuizPage({super.key, required this.config});
  final QuizConfig config;

  @override
  ConsumerState<QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends ConsumerState<QuizPage> {
  int _index = 0;
  final Map<int, List<int>> _answers = {};
  int? _picked;
  bool _checked = false;
  // Sequence items: original indices in current display order.
  List<int> _seqOrder = [];
  // Match items: left row -> chosen right original index; right display order.
  final Map<int, int?> _matchSel = {};
  List<int> _rightsOrder = [];
  final Stopwatch _watch = Stopwatch();
  Timer? _timer;
  int? _secondsLeft;
  bool _clockStarted = false;
  bool _redirected = false;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _initItem(config.questions[_index]);
    // No one-shot gate check here: initState can run before billing has
    // settled, which is how a locked session used to slip through (and
    // how a subscriber could be bounced). build() re-checks on every
    // billing/progress/bank change instead.
  }

  /// The exam clock starts on the first unblocked frame, so time spent
  /// waiting for the entitlement check is not exam time.
  void _ensureClock() {
    if (_clockStarted) return;
    _clockStarted = true;
    _watch.start();
    final limit = widget.config.timeLimitSec;
    if (limit != null) {
      _secondsLeft = limit;
      _timer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted) return;
        setState(() => _secondsLeft = (_secondsLeft ?? 1) - 1);
        if ((_secondsLeft ?? 1) <= 0) _finish();
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  QuizConfig get config => widget.config;

  void _pick(int i) {
    if (config.mode == QuizMode.practice && _checked) return;
    setState(() {
      _picked = i;
      if (config.mode == QuizMode.exam) _answers[_index] = [i];
    });
  }

  void _initItem(Question q) {
    final rnd = config.shuffleSeed == null
        ? Random()
        : Random(config.shuffleSeed! + _index);
    _picked = config.mode == QuizMode.exam &&
            (_answers[_index]?.length == 1) &&
            q.type == 'mcq'
        ? _answers[_index]![0]
        : null;
    _checked = false;
    if (q.type == 'sequence') {
      _seqOrder = List<int>.from(
          _answers[_index] ?? List.generate(q.choices.length, (i) => i));
      if (_answers[_index] == null) _seqOrder.shuffle(rnd);
    } else if (q.type == 'match') {
      _matchSel.clear();
      for (var i = 0; i < q.pairs.length; i++) {
        _matchSel[i] = _answers[_index] != null ? _answers[_index]![i] : null;
      }
      _rightsOrder = List.generate(q.pairs.length, (i) => i)..shuffle(rnd);
    }
  }

  List<int> _currentSelection(Question q) {
    if (q.type == 'sequence') return List.of(_seqOrder);
    if (q.type == 'match') {
      return [for (var i = 0; i < q.pairs.length; i++) _matchSel[i] ?? -1];
    }
    return _picked == null ? const [] : [_picked!];
  }

  bool _selectionComplete(Question q) {
    if (q.type == 'sequence') return _seqOrder.length == q.choices.length;
    if (q.type == 'match') {
      return _matchSel.values.every((v) => v != null);
    }
    return _picked != null;
  }

  Future<void> _check() async {
    final q = config.questions[_index];
    if (!_selectionComplete(q)) return;
    final sel = _currentSelection(q);
    setState(() {
      _checked = true;
      _answers[_index] = sel;
    });
    await ref
        .read(progressProvider.notifier)
        .recordAnswer(q.id, q.isCorrect(sel));
  }

  /// Why this session is blocked for a free user, or null when it may
  /// run. The backstop behind every entry point: Pro modes, any locked
  /// bank question in the pool, and the one-free-mock-a-day limit
  /// (challenge/diagnostic are Pro and never consume the free mock).
  ({String? domainId})? _blockedBy(
      BillingState billing, ProgressData progress, List<Question> bank) {
    if (!billing.gating) return null;
    if (config.proOnly) return (domainId: null);
    final gate = FreeTierGate(
      bank: bank,
      pro: billing.pro,
      rewardedUnlocks: progress.rewardedUnlocks,
    );
    final locked = gate.lockedOnly(config.questions);
    if (locked.isNotEmpty) return (domainId: locked.first.categoryId);
    final isMock = config.mode == QuizMode.exam &&
        config.categoryId != 'challenge' &&
        config.categoryId != 'diagnostic';
    if (isMock && progress.mocksToday >= AppConfig.freeMocksPerDay) {
      return (domainId: null);
    }
    return null;
  }

  void _next() {
    if (_index >= config.questions.length - 1) {
      _finish();
      return;
    }
    setState(() {
      _index++;
      _initItem(config.questions[_index]);
    });
  }

  Future<void> _finish() async {
    if (_finished) return;
    _finished = true;
    _timer?.cancel();
    final outcome = QuizOutcome(
      config: config,
      answers: Map.of(_answers),
      secondsUsed: _watch.elapsed.inSeconds,
    );
    if (config.mode == QuizMode.exam) {
      // Exam answers only count toward stats once, at the end.
      final notifier = ref.read(progressProvider.notifier);
      for (final e in _answers.entries) {
        final q = config.questions[e.key];
        await notifier.recordAnswer(q.id, q.isCorrect(e.value));
      }
      await notifier.recordExam(ExamResult(
        categoryId: config.categoryId,
        correct: outcome.correctCount,
        total: config.questions.length,
        passed: outcome.correctCount >=
            (config.questions.length * AppConfig.passScore).ceil(),
        secondsUsed: outcome.secondsUsed,
        dateIso: DateTime.now().toIso8601String(),
      ));
    }
    if (!mounted) return;
    context.pushReplacement('/results', extra: outcome);
  }

  Future<bool> _confirmQuit() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('quitQuiz')),
        content: Text(ctx.tr('quitQuizBody')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(ctx.tr('keepGoing'))),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(ctx.tr('endSession'))),
        ],
      ),
    );
    return leave ?? false;
  }

  String _fmtTime(int sec) =>
      '${(sec ~/ 60).toString().padLeft(2, '0')}:${(sec % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final progress = ref.watch(progressProvider);
    final billing = ref.watch(billingProvider);
    final bank = ref.watch(allQuestionsProvider).value ?? const <Question>[];
    // Finishing records the mock, which makes mocksToday hit the limit;
    // that must land on results, not bounce this route to the paywall.
    final blocked = _finished ? null : _blockedBy(billing, progress, bank);
    if (blocked != null) {
      // Never render paid content. While billing is still settling, wait
      // (a subscriber whose entitlement is loading is not bounced); once
      // settled and still blocked, replace this route with the paywall.
      // Rebuilds from billing changes re-run this check, so Pro arriving
      // late unblocks the session in place.
      if (billing.ready && !_redirected) {
        _redirected = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            context.pushReplacement('/paywall',
                extra: PaywallArgs(
                    source: PaywallSource.limit,
                    domainId: blocked.domainId));
          }
        });
      }
      return const Scaffold(
          body: PageBody(maxWidth: 1100, child: Center(child: CircularProgressIndicator())));
    }
    _ensureClock();
    final q = config.questions[_index];
    final bookmarked = progress.bookmarks.contains(q.id);
    final isExam = config.mode == QuizMode.exam;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _confirmQuit() && context.mounted) context.pop();
      },
      child: Scaffold(
        appBar: AppBar(
          // The countdown lives in the title row, not in the actions: with the
          // title, two icon buttons and the clock all in the bar, the actions
          // row ran past the screen edge in Arabic and the clock was cut in
          // half. In the title row the title takes what is left and ellipsizes,
          // so the clock is always whole, in both directions.
          title: Row(
            children: [
              Expanded(
                child: Text(config.title,
                    maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
              if (_secondsLeft != null)
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 12),
                  child: Text(
                    _fmtTime(_secondsLeft!),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: (_secondsLeft! < 60)
                          ? AppColors.wrong(context)
                          : Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: context.tr('glossaryTitle'),
              // A book, not the letters "abc": the letters read as a text-size
              // control, and one person who has stared at this screen for hours
              // read them that way. The open book stays for the source link, so
              // this is the closed one and the two are not mistaken for each
              // other.
              icon: const Icon(Icons.book_outlined),
              onPressed: () => context.push('/glossary'),
            ),
            IconButton(
              tooltip: context.tr(bookmarked ? 'bookmarkRemove' : 'bookmarkAdd'),
              icon: Icon(bookmarked ? Icons.bookmark : Icons.bookmark_border),
              onPressed: () =>
                  ref.read(progressProvider.notifier).toggleBookmark(q.id),
            ),
          ],
        ),
        body: PageBody(maxWidth: 1100, child: Column(
          children: [
            LinearProgressIndicator(
              value: (_index + 1) / config.questions.length,
              minHeight: 4,
            ),
            Expanded(
              // The stem starts at the top of the reading area and the options
              // follow it. Centring a short question left a fifth of the screen
              // empty above it, which read as a missing question rather than as
              // space, and the action button is pinned below the scroll area
              // anyway, so there was no gap for centring to close.
              child: LayoutBuilder(
                builder: (context, viewport) => SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: ConstrainedBox(
                    constraints:
                        BoxConstraints(minHeight: viewport.maxHeight - 32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.start,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                  Text(
                    context.tr('questionOf', {
                      'current': '${_index + 1}',
                      'total': '${config.questions.length}',
                    }),
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: ExamContent(
                          child: Text(q.question,
                              style: Theme.of(context).textTheme.titleLarge,
                              textDirection: directionFor(q.question)),
                        ),
                      ),
                      ReadAloudButton(
                        text: '${q.question}. ${[
                          for (var k = 0; k < q.choices.length; k++)
                            '${String.fromCharCode(65 + k)}. ${q.choices[k]}'
                        ].join('. ')}',
                      ),
                    ],
                  ),
                  if (Localizations.localeOf(context).languageCode != 'en')
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(context.tr('questionsEnglishNote'),
                          style: Theme.of(context).textTheme.bodySmall),
                    ),
                  const SizedBox(height: 16),
                  if (q.type == 'sequence')
                    _SequenceEditor(
                      question: q,
                      order: _seqOrder,
                      showResult: !isExam && _checked,
                      onReorder: (oldI, newI) {
                        if (!isExam && _checked) return;
                        setState(() {
                          final item = _seqOrder.removeAt(oldI);
                          _seqOrder.insert(newI, item);
                          if (isExam) _answers[_index] = List.of(_seqOrder);
                        });
                      },
                    )
                  else if (q.type == 'match')
                    _MatchEditor(
                      question: q,
                      selection: _matchSel,
                      rightsOrder: _rightsOrder,
                      showResult: !isExam && _checked,
                      onPick: (left, right) {
                        if (!isExam && _checked) return;
                        setState(() {
                          // A right value can only be used once.
                          for (final e in _matchSel.entries) {
                            if (e.value == right) _matchSel[e.key] = null;
                          }
                          _matchSel[left] = right;
                          if (isExam) {
                            _answers[_index] = _currentSelection(q);
                          }
                        });
                      },
                    )
                  else
                    for (var i = 0; i < q.choices.length; i++)
                      ExamContent(
                        child: _ChoiceTile(
                          text: q.choices[i],
                          index: i,
                          picked: _picked == i,
                          checked: _checked,
                          isCorrect: i == q.answerIndex,
                          showResult: !isExam && _checked,
                          onTap: () => _pick(i),
                        ),
                      ),
                  if (!isExam && _checked) ...[
                    const SizedBox(height: 16),
                    ExamContent(
                        child: _ExplanationCard(
                            correct: q.isCorrect(_currentSelection(q)),
                            question: q)),
                      ],
                  ],
                    ),
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  width: double.infinity,
                  child: isExam
                      ? FilledButton(
                          onPressed: _selectionComplete(q) ? _next : null,
                          child: Text(_index == config.questions.length - 1
                              ? context.tr('finishQuiz')
                              : context.tr('nextQuestion')),
                        )
                      : _checked
                          ? FilledButton(
                              onPressed: _next,
                              child: Text(
                                  _index == config.questions.length - 1
                                      ? context.tr('finishQuiz')
                                      : context.tr('nextQuestion')),
                            )
                          : FilledButton(
                              onPressed:
                                  _selectionComplete(q) ? _check : null,
                              child: Text(context.tr('checkAnswer')),
                            ),
                ),
              ),
            ),
          ],
        )),
      ),
    );
  }
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    required this.text,
    required this.index,
    required this.picked,
    required this.checked,
    required this.isCorrect,
    required this.showResult,
    required this.onTap,
  });

  final String text;
  final int index;
  final bool picked;
  final bool checked;
  final bool isCorrect;
  final bool showResult;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    Color? border;
    Color? fill;
    IconData? icon;
    if (showResult) {
      if (isCorrect) {
        border = AppColors.correct(context);
        fill = AppColors.correctFill(context);
        icon = Icons.check_circle;
      } else if (picked) {
        border = AppColors.wrong(context);
        fill = AppColors.wrongFill(context);
        icon = Icons.cancel;
      }
    } else if (picked) {
      border = Theme.of(context).colorScheme.primary;
      fill = Theme.of(context).colorScheme.primary.withValues(alpha: 0.10);
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: fill ?? Theme.of(context).colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: border ?? Theme.of(context).colorScheme.outlineVariant,
                width: border != null ? 1.6 : 1,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                    child: Text(text, textDirection: directionFor(text))),
                if (icon != null) ...[
                  const SizedBox(width: 8),
                  Icon(icon,
                      size: 20,
                      color: isCorrect ? AppColors.correct(context) : AppColors.wrong(context)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ExplanationCard extends StatelessWidget {
  const _ExplanationCard({required this.correct, required this.question});
  final bool correct;
  final Question question;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(correct ? Icons.check_circle : Icons.cancel,
                    size: 18,
                    color: correct ? AppColors.correct(context) : AppColors.wrong(context)),
                const SizedBox(width: 6),
                Text(
                  correct
                      ? context.tr('correctAnswer')
                      : context.tr('wrongAnswer'),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: correct ? AppColors.correct(context) : AppColors.wrong(context),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            // No "Explanation" label above the text: the verdict line above
            // already says what this is, and a heading between the verdict and
            // the sentence just adds one more thing to read at eleven at night.
            ExplanationText(question),
            const SizedBox(height: 10),
            // Long objective references wrap instead of clipping at the edge.
            // Tapping opens the official objectives the tag points at, which is
            // the "link to the source" complaint every competitor gets.
            InkWell(
              onTap: () => _openSource(context, question),
              child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                border: Border.all(
                    color: Theme.of(context).colorScheme.outlineVariant),
                borderRadius: BorderRadius.circular(3),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.menu_book_outlined,
                      size: 15,
                      color: Theme.of(context).colorScheme.onSurfaceVariant),
                  const SizedBox(width: 6),
                  Expanded(
                    // Label and reference are different scripts, so they are
                    // laid out separately: joined into one string the colon
                    // between them lands on the wrong side.
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${context.tr('sourceLabel')}: ',
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant)),
                        Expanded(
                          child: Text(
                            localizedSource(question.source,
                                Localizations.localeOf(context).languageCode),
                            textDirection: directionFor(question.source),
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.open_in_new,
                      size: 14,
                      color: Theme.of(context).colorScheme.onSurfaceVariant),
                ],
              ),
              ),
            ),
            const SizedBox(height: 4),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: () => _reportQuestion(question),
                icon: const Icon(Icons.flag_outlined, size: 16),
                label: Text(context.tr('reportQuestion')),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  minimumSize: const Size(0, 36),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Drag-to-order editor for sequence items. [order] holds the original
/// choice indices in current display order; the item is correct when the
/// authored order is restored.
class _SequenceEditor extends StatelessWidget {
  const _SequenceEditor({
    required this.question,
    required this.order,
    required this.showResult,
    required this.onReorder,
  });

  final Question question;
  final List<int> order;
  final bool showResult;
  final void Function(int oldIndex, int newIndex) onReorder;

  @override
  Widget build(BuildContext context) {
    return ReorderableListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      buildDefaultDragHandles: true,
      itemCount: order.length,
      onReorderItem: onReorder,
      itemBuilder: (context, i) {
        final orig = order[i];
        final correctSpot = orig == i;
        Color? border;
        IconData? icon;
        if (showResult) {
          border = correctSpot
              ? AppColors.correct(context)
              : AppColors.wrong(context);
          icon = correctSpot ? Icons.check_circle : Icons.cancel;
        }
        return Container(
          key: ValueKey('seq_$orig'),
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: border ?? Theme.of(context).colorScheme.outlineVariant,
              width: border != null ? 1.6 : 1,
            ),
          ),
          child: Row(
            children: [
              Text(localizeDigits('${i + 1}.', Localizations.localeOf(context).languageCode),
                  style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(width: 10),
              Expanded(
                  child: Text(question.choices[orig],
                      textDirection: TextDirection.ltr)),
              if (icon != null)
                Icon(icon,
                    size: 20,
                    color: correctSpot
                        ? AppColors.correct(context)
                        : AppColors.wrong(context)),
            ],
          ),
        );
      },
    );
  }
}

/// Pair-matching editor: every left row gets a dropdown of right values.
/// Each right value can be used once. Correct when every left row holds
/// its authored right value.
class _MatchEditor extends StatelessWidget {
  const _MatchEditor({
    required this.question,
    required this.selection,
    required this.rightsOrder,
    required this.showResult,
    required this.onPick,
  });

  final Question question;
  final Map<int, int?> selection;
  final List<int> rightsOrder;
  final bool showResult;
  final void Function(int left, int right) onPick;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var left = 0; left < question.pairs.length; left++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: showResult
                      ? (selection[left] == left
                          ? AppColors.correct(context)
                          : AppColors.wrong(context))
                      : Theme.of(context).colorScheme.outlineVariant,
                  width: showResult ? 1.6 : 1,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                      child: Text(question.pairs[left][0],
                          textDirection: TextDirection.ltr)),
                  const SizedBox(width: 10),
                  // The right-hand values are full sentences. Given its own
                  // intrinsic width the menu pushed the row 107px past the
                  // card and drew the overflow stripes over the screen (the
                  // Arabic mock capture, musa #3). It gets half the row and
                  // ellipsizes instead of overflowing.
                  Flexible(
                    child: DropdownButton<int>(
                      value: selection[left],
                      isExpanded: true,
                      hint: Text(context.tr('matchPick')),
                      underline: const SizedBox.shrink(),
                      items: [
                        for (final r in rightsOrder)
                          DropdownMenuItem<int>(
                            value: r,
                            child: Text(question.pairs[r][1],
                                textDirection: TextDirection.ltr,
                                overflow: TextOverflow.ellipsis),
                          ),
                      ],
                      onChanged: showResult
                          ? null
                          : (v) {
                              if (v != null) onPick(left, v);
                            },
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Opens the official objectives document for the tagged objective.
Future<void> _openSource(BuildContext context, Question question) async {
  final uri = Uri.parse(AppConfig.objectivesUrl);
  final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(context.tr('openFailed'))),
    );
  }
}

/// Reports a wrong or unclear question. The body carries the question id so a
/// reply can find it in the bank without guessing.
Future<void> _reportQuestion(Question question) async {
  final body = 'Question id: ${question.id}\n'
      'Reference: ${question.source}\n\n'
      'What is wrong with it:\n';
  final uri = Uri(
    scheme: 'mailto',
    path: AppConfig.supportEmail,
    query: 'subject=${Uri.encodeComponent('Question ${question.id}')}'
        '&body=${Uri.encodeComponent(body)}',
  );
  await launchUrl(uri);
}
