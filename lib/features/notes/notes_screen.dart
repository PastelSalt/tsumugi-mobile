import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/query_params.dart';
import '../../core/data/selectors.dart';
import '../../core/data/workspace_store.dart';
import '../../core/theme/tokens.dart';
import '../../shared/widgets/filters.dart';
import '../../shared/widgets/layout.dart';
import '../../shared/widgets/records.dart';
import '../../shared/widgets/states.dart';

/// Notes: the personal notepad (website `NotesPage`). Query: `project` (all|none|id), `tag`.
class NotesScreen extends ConsumerStatefulWidget {
  const NotesScreen({super.key, required this.params});

  final Map<String, String> params;

  @override
  ConsumerState<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends ConsumerState<NotesScreen> {
  String _search = '';

  Future<void> _add(String project) async {
    final router = GoRouter.of(context);
    final id = await ref
        .read(sessionProvider.notifier)
        .createNote(
          projectId: project == 'all' || project == 'none' ? null : project,
        );
    if (id != null) router.go('/notes/$id');
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(workspaceDataProvider);
    final project = widget.params['project'] ?? 'all';
    final tag = widget.params['tag'] ?? 'all';
    final needle = _search.trim().toLowerCase();
    final list = [
      for (final n in data.notesFor(project))
        if ((tag == 'all' || n.tags.contains(tag)) &&
            (needle.isEmpty ||
                '${n.title} ${n.body ?? n.excerpt} ${n.tags.join(' ')}'
                    .toLowerCase()
                    .contains(needle)))
          n,
    ];
    final tags = {for (final n in data.notes) ...n.tags}.toList()..sort();
    final filterCount = (project != 'all' ? 1 : 0) + (tag != 'all' ? 1 : 0);
    void reset() {
      setState(() => _search = '');
      context.setQueryParams({'project': null, 'tag': null});
    }

    final newNote = FilledButton.icon(
      onPressed: () => _add(project),
      icon: const Icon(LucideIcons.plus, size: 18),
      label: const Text('New note'),
    );

    return ListView(
      padding: const EdgeInsets.all(AppTokens.pageGutter),
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppTokens.space2,
          runSpacing: AppTokens.space2,
          children: [
            Semantics(
              header: true,
              child: Text(
                'Notes',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            ),
            newNote,
          ],
        ),
        const SizedBox(height: AppTokens.space3),
        StateGate(
          empty: EmptyState(
            title: 'Write your first note',
            body: 'Ideas, plans, and anything you want to keep.',
            action: newNote,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SearchFilterBar(
                hint: 'Search notes',
                onSearch: (v) => setState(() => _search = v),
                filterCount: filterCount,
                onFilter: () => showFilterSheet(
                  context,
                  onReset: reset,
                  builder: (context, refresh) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FilterField(
                        label: 'Project',
                        value: project,
                        options: [
                          ('all', 'All notes'),
                          ('none', 'No project'),
                          for (final p in data.activeProjects) (p.id, p.name),
                        ],
                        onChanged: (v) {
                          context.setQueryParams({
                            'project': v == 'all' ? null : v,
                          });
                          refresh();
                        },
                      ),
                      if (tags.isNotEmpty)
                        FilterField(
                          label: 'Tag',
                          value: tag,
                          options: [
                            ('all', 'Any tag'),
                            for (final x in tags) (x, '#$x'),
                          ],
                          onChanged: (v) {
                            context.setQueryParams({
                              'tag': v == 'all' ? null : v,
                            });
                            refresh();
                          },
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppTokens.space2),
              if (data.notes.isEmpty)
                EmptyState(
                  title: 'Write your first note',
                  body: 'Ideas, plans, and anything you want to keep. A note can stand alone or belong to a project.',
                  action: newNote,
                )
              else if (list.isEmpty)
                NoResults(onClear: reset)
              else
                Column(
                  spacing: AppTokens.space2,
                  children: [
                    for (final n in list)
                      NoteRow(
                        note: n,
                        onTap: () => context.go('/notes/${n.id}'),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}
