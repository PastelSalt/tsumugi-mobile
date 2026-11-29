import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/data/autosave.dart';
import '../../core/data/models.dart';
import '../../core/data/selectors.dart';
import '../../core/data/workspace_store.dart';
import '../../core/net/api_client.dart';
import '../../core/net/live_store.dart';
import '../../core/theme/tokens.dart';
import '../../shared/widgets/confirm_discard.dart';
import '../../shared/widgets/layout.dart';
import '../../shared/widgets/markdown_view.dart';
import '../../shared/widgets/states.dart';
import '../../shared/widgets/undo_toast.dart';

/// The longest text a note holds (the server's limit).
const noteBodyLimit = 50000;

/// Opens one note. Signed in, its text is loaded first; in the demo it is already here.
class NoteScreen extends ConsumerStatefulWidget {
  const NoteScreen({super.key, required this.noteId});

  final String noteId;

  @override
  ConsumerState<NoteScreen> createState() => _NoteScreenState();
}

class _NoteScreenState extends ConsumerState<NoteScreen> {
  Note? _loaded;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (ref.read(liveProvider) == null) return;
    setState(() => _error = null);
    try {
      final note = await ref.read(liveGatewayProvider).getNote(widget.noteId);
      if (mounted) setState(() => _loaded = note);
    } on ApiError catch (e) {
      if (mounted) {
        setState(
          () => _error = e.status == 404
              ? 'That note is no longer here.'
              : e.message,
        );
      }
    }
  }

  void _back() => context.canPop() ? context.pop() : context.go('/notes');

  Widget _message(String title, String body, {VoidCallback? retry}) => ListView(
    padding: const EdgeInsets.all(AppTokens.pageGutter),
    children: [
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: _back,
          icon: const Icon(LucideIcons.chevronLeft, size: 16),
          label: const Text('Notes'),
        ),
      ),
      EmptyState(
        title: title,
        body: body,
        action: retry == null
            ? null
            : OutlinedButton(onPressed: retry, child: const Text('Try again')),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final live = ref.watch(liveProvider) != null;
    final entry = ref.watch(workspaceDataProvider).noteById(widget.noteId);
    if (_error != null) {
      return _message('We couldn’t open that note', _error!, retry: _load);
    }
    final note = live ? _loaded : entry;
    if (note == null) {
      if (live && entry != null) {
        return const Center(child: CircularProgressIndicator());
      }
      return _message(
        'Note not found',
        'It may have been deleted, or the link is wrong.',
      );
    }
    return _Editor(key: ValueKey(note.id), note: note, onBack: _back);
  }
}

class _Editor extends ConsumerStatefulWidget {
  const _Editor({super.key, required this.note, required this.onBack});

  final Note note;
  final VoidCallback onBack;

  @override
  ConsumerState<_Editor> createState() => _EditorState();
}

class _EditorState extends ConsumerState<_Editor> with WidgetsBindingObserver {
  late final TextEditingController _title = TextEditingController(
    text: widget.note.title == 'Untitled note' ? '' : widget.note.title,
  );
  late final TextEditingController _body = TextEditingController(
    text: widget.note.body ?? '',
  );
  late final NoteAutosave _saver;
  String _mode = 'write';
  SaveState _state = SaveState.saved;
  String _problem = '';
  bool _deleted = false;

  @override
  void initState() {
    super.initState();
    // Captured now: the last save may run after this screen has gone.
    final live = ref.read(liveProvider) != null;
    final gateway = ref.read(liveGatewayProvider);
    final session = ref.read(sessionProvider.notifier);
    final id = widget.note.id;
    _saver = NoteAutosave(
      initial: NoteText(
        widget.note.title,
        widget.note.body ?? '',
        widget.note.revision,
      ),
      save: (title, body, revision) async {
        if (!live) {
          session.editDemoNote(id, (n) => n.copyWith(title: title, body: body));
          return revision + 1;
        }
        try {
          final saved = await gateway.patchNote(id, {
            'title': title,
            'body': body,
            'baseRevision': revision,
          });
          return saved.revision;
        } on ApiError catch (e) {
          final current = e.details;
          if (e.status == 412 && current is Map && current['current'] is Map) {
            final c = current['current'] as Map;
            throw NoteConflict(
              NoteText(
                c['title'] as String,
                c['body'] as String,
                c['revision'] as int,
              ),
            );
          }
          rethrow;
        }
      },
      report: (state, error) {
        // The last save can finish after the screen has gone.
        if (!mounted) return;
        setState(() {
          _state = state;
          _problem = error is ApiError
              ? error.message
              : 'Something went wrong.';
        });
      },
    );
    WidgetsBinding.instance.addObserver(this);
  }

  /// Leaving the app saves what is unsaved.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _saver.flush();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (!_deleted) {
      final saver = _saver;
      // Not during the dispose itself: a demo save changes app state.
      Future.microtask(saver.flush);
    }
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  void _changed() {
    final title = _title.text.trim();
    _saver.change(
      title: title.isEmpty ? 'Untitled note' : title,
      body: _body.text,
    );
    setState(() {});
  }

  /// Project, pin and tags save at once; they do not touch the text.
  Future<void> _setMeta(
    Map<String, Object?> patch,
    Note Function(Note) demo,
  ) async {
    if (ref.read(liveProvider) == null) {
      ref.read(sessionProvider.notifier).editDemoNote(widget.note.id, demo);
      return;
    }
    try {
      await ref.read(liveGatewayProvider).patchNote(widget.note.id, patch);
    } on ApiError catch (e) {
      ref.read(liveErrorProvider.notifier).report(e);
    }
  }

  Future<void> _chooseProject(Note entry) async {
    final projects = ref.read(workspaceDataProvider).activeProjects;
    final chosen = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      builder: (sheet) => ListView(
        shrinkWrap: true,
        children: [
          for (final (id, name) in [
            ('', 'No project'),
            for (final p in projects) (p.id, p.name),
          ])
            ListTile(
              minTileHeight: AppTokens.minTarget,
              title: Text(name),
              trailing: (entry.projectId ?? '') == id
                  ? const Icon(LucideIcons.check, size: 18)
                  : null,
              onTap: () => Navigator.of(sheet).pop(id),
            ),
        ],
      ),
    );
    if (chosen == null) return;
    await _setMeta(
      {'projectId': chosen.isEmpty ? null : chosen},
      (n) => chosen.isEmpty
          ? n.copyWith(clearProject: true)
          : n.copyWith(projectId: chosen),
    );
  }

  Future<void> _editTags(Note entry) async {
    final controller = TextEditingController(text: entry.tags.join(', '));
    final value = await showDialog<String>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Tags'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            helperText: 'Separate with commas.',
          ),
          onSubmitted: (v) => Navigator.of(dialog).pop(v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialog).pop(controller.text),
            child: const Text('Save tags'),
          ),
        ],
      ),
    );
    if (value == null) return;
    final tags = <String>{
      for (final t in value.split(','))
        if (t.trim().isNotEmpty)
          t.trim().toLowerCase().substring(
            0,
            t.trim().length > 30 ? 30 : t.trim().length,
          ),
    }.take(20).toList();
    await _setMeta({'tags': tags}, (n) => n.copyWith(tags: tags));
  }

  Future<void> _delete() async {
    _saver.cancel();
    await _saver.flush();
    if (!mounted) return;
    final session = ref.read(sessionProvider.notifier);
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    final title = _title.text.trim().isEmpty ? 'Untitled note' : _title.text;
    _deleted = true;
    final back = widget.onBack;
    final ok = await session.deleteNote(widget.note.id);
    if (!ok) {
      _deleted = false;
      return;
    }
    back();
    if (overlay != null && overlay.mounted) {
      UndoToast.showIn(
        overlay,
        message: 'Deleted the note “$title”',
        onUndo: session.undo,
      );
    }
  }

  Widget _banner(String text, List<Widget> actions) => Container(
    margin: const EdgeInsets.only(bottom: AppTokens.space3),
    padding: const EdgeInsets.all(AppTokens.space3),
    decoration: BoxDecoration(
      color: context.tokens.butterSoft,
      borderRadius: BorderRadius.circular(AppTokens.radiusSm),
    ),
    child: Semantics(
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(text),
          const SizedBox(height: AppTokens.space2),
          Wrap(spacing: AppTokens.space2, children: actions),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final data = ref.watch(workspaceDataProvider);
    // The list entry holds what changes outside the text: project, pin and tags.
    final entry = data.noteById(widget.note.id) ?? widget.note;
    final project = entry.projectId == null
        ? null
        : data.projectById(entry.projectId!);
    final readOnly = project?.archived ?? false;
    final demo = ref.watch(liveProvider) == null;
    final status = readOnly
        ? 'Read only'
        : switch (_state) {
            SaveState.saved => demo ? 'Saved until you close the app' : 'Saved',
            SaveState.dirty => 'Not saved yet',
            SaveState.saving => 'Saving…',
            SaveState.failed => 'Not saved',
            SaveState.conflict => 'Changed elsewhere',
          };
    final atRisk = _state == SaveState.failed || _state == SaveState.conflict;

    return PopScope(
      canPop: !atRisk,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await confirmDiscard(context, 'Leave without saving?')) {
          _deleted = true;
          widget.onBack();
        }
      },
      child: ListView(
        padding: const EdgeInsets.all(AppTokens.pageGutter),
        children: [
          Row(
            children: [
              TextButton.icon(
                onPressed: () async {
                  if (atRisk &&
                      !await confirmDiscard(context, 'Leave without saving?')) {
                    return;
                  }
                  if (atRisk) _deleted = true;
                  widget.onBack();
                },
                icon: const Icon(LucideIcons.chevronLeft, size: 16),
                label: const Text('Notes'),
              ),
              const Spacer(),
              IconButton(
                tooltip: entry.pinned ? 'Unpin note' : 'Pin note to the top',
                isSelected: entry.pinned,
                onPressed: readOnly
                    ? null
                    : () => _setMeta({
                        'pinned': !entry.pinned,
                      }, (n) => n.copyWith(pinned: !entry.pinned)),
                icon: Icon(
                  entry.pinned ? LucideIcons.pinOff : LucideIcons.pin,
                  size: 20,
                ),
              ),
              IconButton(
                tooltip: 'Delete note',
                onPressed: readOnly ? null : _delete,
                icon: const Icon(LucideIcons.trash2, size: 20),
              ),
            ],
          ),
          Semantics(
            liveRegion: true,
            child: Text(
              status,
              style: TextStyle(
                fontSize: AppTokens.textMeta,
                color: atRisk ? t.dangerText : t.muted,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: AppTokens.space2),
          if (_state == SaveState.conflict)
            _banner(
              'This note changed somewhere else. Choose which text to keep.',
              [
                FilledButton(
                  onPressed: _saver.keepMine,
                  child: const Text('Keep mine'),
                ),
                OutlinedButton(
                  onPressed: () {
                    final theirs = _saver.useTheirs();
                    if (theirs == null) return;
                    _title.text = theirs.title;
                    _body.text = theirs.body;
                    setState(() {});
                  },
                  child: const Text('Use theirs'),
                ),
              ],
            ),
          if (_state == SaveState.failed)
            _banner('$_problem Your text is still here.', [
              FilledButton(onPressed: _saver.flush, child: const Text('Retry')),
            ]),
          TextField(
            controller: _title,
            readOnly: readOnly,
            maxLength: 200,
            style: Theme.of(context).textTheme.titleLarge,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Title',
              hintText: 'Untitled note',
              counterText: '',
            ),
            onChanged: (_) => _changed(),
          ),
          const SizedBox(height: AppTokens.space2),
          Wrap(
            spacing: AppTokens.space2,
            runSpacing: AppTokens.space2,
            children: [
              OutlinedButton.icon(
                onPressed: readOnly ? null : () => _chooseProject(entry),
                icon: const Icon(LucideIcons.folderKanban, size: 16),
                label: Text(project?.name ?? 'No project'),
              ),
              OutlinedButton.icon(
                onPressed: readOnly ? null : () => _editTags(entry),
                icon: const Icon(LucideIcons.hash, size: 16),
                label: Text(
                  entry.tags.isEmpty ? 'Add tags' : entry.tags.join(', '),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space3),
          SegmentedToggle(
            label: 'Note view',
            value: _mode,
            onChanged: (v) {
              _saver.flush();
              setState(() => _mode = v);
            },
            options: const [('write', 'Write'), ('preview', 'Preview')],
          ),
          const SizedBox(height: AppTokens.space3),
          if (_mode == 'write')
            TextField(
              controller: _body,
              readOnly: readOnly,
              minLines: 12,
              maxLines: null,
              maxLength: noteBodyLimit,
              keyboardType: TextInputType.multiline,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Text',
                alignLabelWithHint: true,
                hintText: 'Write here. Markdown works: ## heading, - list.',
              ),
              onChanged: (_) => _changed(),
            )
          else if (_body.text.trim().isEmpty)
            Text('Nothing written yet.', style: TextStyle(color: t.muted))
          else
            MarkdownView(_body.text),
        ],
      ),
    );
  }
}
