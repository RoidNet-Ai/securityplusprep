import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/data/question_repository.dart';
import '../../core/l10n/direction.dart';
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
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          autofocus: true,
          decoration: InputDecoration(
            hintText: context.tr('searchHint'),
            border: InputBorder.none,
          ),
          onChanged: _run,
        ),
      ),
      body: _searching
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
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    FilledButton.icon(
                      icon: const Icon(Icons.play_arrow),
                      label: Text(
                          '${context.tr('practiceStart')} (${_results.length})'),
                      onPressed: () => context.push('/quiz',
                          extra: QuizConfig(
                            title: '"$_query"',
                            questions: List.of(_results)..shuffle(),
                            mode: QuizMode.practice,
                            categoryId: 'search',
                          )),
                    ),
                    const SizedBox(height: 12),
                    for (final q in _results)
                      Card(
                        child: ListTile(
                          title: Text(q.question,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textDirection: directionFor(q.question)),
                          subtitle: Text(q.source,
                              textDirection: directionFor(q.source),
                              style: Theme.of(context).textTheme.labelSmall),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => context.push('/quiz',
                              extra: QuizConfig(
                                title: '"$_query"',
                                questions: [q],
                                mode: QuizMode.practice,
                                categoryId: 'search',
                              )),
                        ),
                      ),
                  ],
                ),
    );
  }
}
