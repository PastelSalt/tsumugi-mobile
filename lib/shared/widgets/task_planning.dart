// The parts of a task sheet that plan the work: start date, what it waits on, its link and its
// progress updates (website `TaskPlanning.jsx`).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/data/format.dart';
import '../../core/data/models.dart';
import '../../core/data/selectors.dart';
import '../../core/data/status.dart';
import '../../core/data/workspace_store.dart';
import '../../core/theme/tokens.dart';
import 'linked_text.dart';
import 'record_sheets.dart';
import 'task_actions.dart';

/// The longest progress update (the server's limit).
const updateLimit = 1000;
const _prerequisiteLimit = 50;
const _updatesLimit = 100;

Widget _heading(BuildContext context, String text) => Semantics(
  header: true,
  child: Text(text, style: Theme.of(context).textTheme.titleMedium),
);

/// The start date, with a picker that cannot go past the due date.
class StartDate extends ConsumerWidget {
  const StartDate({super.key, required this.task});
  final Task task;

  Future<void> _pick(BuildContext context, WidgetRef ref) async {
    final actions = TaskActions(context, ref);
    final latest = task.due == null
        ? DateTime(2029, 12, 31)
        : parseDay(task.due!);
    var initial = parseDay(task.start ?? demoToday);
    if (initial.isAfter(latest)) initial = latest;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2025),
      lastDate: latest,
      helpText: 'Starts on',
    );
    if (picked == null) return;
    actions.setStart(
      task,
      addDays(demoToday, picked.difference(parseDay(demoToday)).inDays),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Wrap(
      spacing: AppTokens.space2,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        OutlinedButton.icon(
          onPressed: () => _pick(context, ref),
          icon: const Icon(LucideIcons.calendar, size: 16),
          label: Text(
            task.start == null
                ? 'Add a start date'
                : 'Starts ${formatDate(task.start!)}',
          ),
        ),
        if (task.start != null)
          TextButton(
            onPressed: () => TaskActions(context, ref).setStart(task, null),
            child: const Text('Remove start date'),
          ),
      ],
    );
  }
}

/// Tasks to finish first. Each opens that task over this one; they inform and never block.
class WaitsOn extends ConsumerWidget {
  const WaitsOn({super.key, required this.task});
  final Task task;

  Future<void> _add(
    BuildContext context,
    WidgetRef ref,
    List<Task> choices,
  ) async {
    final actions = TaskActions(context, ref);
    final chosen = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (sheet) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(sheet).height * 0.7,
        ),
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final t in choices)
              ListTile(
                minTileHeight: AppTokens.minTarget,
                title: Text(t.title),
                subtitle: Text(t.status),
                onTap: () => Navigator.of(sheet).pop(t.id),
              ),
          ],
        ),
      ),
    );
    if (chosen != null) {
      actions.setPrerequisites(task, [...task.prerequisiteIds, chosen]);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(workspaceDataProvider);
    final needed = [for (final id in task.prerequisiteIds) ?data.taskById(id)];
    final choices = data.pickable(task);
    final canAdd =
        choices.isNotEmpty && task.prerequisiteIds.length < _prerequisiteLimit;
    if (needed.isEmpty && !canAdd) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _heading(context, 'Waits on'),
        for (final other in needed)
          Row(
            children: [
              Expanded(
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  minTileHeight: AppTokens.minTarget,
                  leading: Icon(
                    statusStyles[StatusDomain.work]![other.status]!.icon,
                    size: 18,
                    semanticLabel: other.status,
                  ),
                  title: Text(other.title),
                  onTap: () => showRecordSheet(context, 'Task', other.id),
                ),
              ),
              IconButton(
                tooltip: 'Stop waiting on ${other.title}',
                icon: const Icon(LucideIcons.x, size: 18),
                onPressed: () =>
                    TaskActions(context, ref).setPrerequisites(task, [
                      for (final id in task.prerequisiteIds)
                        if (id != other.id) id,
                    ]),
              ),
            ],
          ),
        if (canAdd)
          TextButton.icon(
            onPressed: () => _add(context, ref, choices),
            icon: const Icon(LucideIcons.plus, size: 16),
            label: const Text('Add a task to wait on'),
          ),
      ],
    );
  }
}

/// The task's one web address. Tapping it copies it: the app opens no browser.
class TaskLink extends ConsumerWidget {
  const TaskLink({super.key, required this.task});
  final Task task;

  Future<void> _edit(BuildContext context, WidgetRef ref) async {
    final actions = TaskActions(context, ref);
    final controller = TextEditingController(text: task.link);
    String? problem;
    final value = await showDialog<String>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (context, setState) {
          void save() {
            final text = controller.text.trim();
            if (text.isNotEmpty &&
                !RegExp(
                  r'^https?://\S+$',
                  caseSensitive: false,
                ).hasMatch(text)) {
              setState(
                () => problem =
                    'Enter a web address that starts with http:// or https://.',
              );
              return;
            }
            Navigator.of(dialog).pop(text);
          }

          return AlertDialog(
            title: const Text('Link'),
            content: TextField(
              controller: controller,
              autofocus: true,
              maxLength: 2000,
              keyboardType: TextInputType.url,
              decoration: InputDecoration(
                hintText: 'https://',
                errorText: problem,
                errorMaxLines: 3,
                counterText: '',
              ),
              onSubmitted: (_) => save(),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialog).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton(onPressed: save, child: const Text('Save link')),
            ],
          );
        },
      ),
    );
    if (value != null && value != task.link) actions.setLink(task, value);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (task.link.isEmpty) {
      return Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: () => _edit(context, ref),
          icon: const Icon(LucideIcons.plus, size: 16),
          label: const Text('Add a link'),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LinkedText(task.link),
        Wrap(
          spacing: AppTokens.space2,
          children: [
            TextButton.icon(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: task.link));
                showLinkCopied(context);
              },
              icon: const Icon(LucideIcons.copy, size: 16),
              label: const Text('Copy link'),
            ),
            TextButton(
              onPressed: () => _edit(context, ref),
              child: const Text('Change link'),
            ),
          ],
        ),
      ],
    );
  }
}

/// Short dated notes on progress, newest first.
class TaskUpdates extends ConsumerStatefulWidget {
  const TaskUpdates({super.key, required this.task});
  final Task task;

  @override
  ConsumerState<TaskUpdates> createState() => _TaskUpdatesState();
}

class _TaskUpdatesState extends ConsumerState<TaskUpdates> {
  final _text = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final body = _text.text.trim();
    if (body.isEmpty || _busy) return;
    setState(() => _busy = true);
    final ok = await ref
        .read(sessionProvider.notifier)
        .addTaskUpdate(widget.task.id, body);
    if (!mounted) return;
    if (ok) _text.clear();
    setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final updates = widget.task.updates;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _heading(context, 'Updates'),
        const SizedBox(height: AppTokens.space2),
        if (updates.length < _updatesLimit) ...[
          TextField(
            controller: _text,
            minLines: 2,
            maxLines: 4,
            maxLength: updateLimit,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Add an update',
              hintText: 'What happened?',
              counterText: '',
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: AppTokens.space2),
          OutlinedButton(
            onPressed: _busy || _text.text.trim().isEmpty ? null : _add,
            child: Text(_busy ? 'Adding…' : 'Add update'),
          ),
        ],
        for (final u in updates)
          Padding(
            padding: const EdgeInsets.only(top: AppTokens.space2),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LinkedText(u.body),
                      Text(
                        '${formatDate(u.at.substring(0, 10))}, ${u.at.substring(11, 16)}',
                        style: TextStyle(
                          fontSize: AppTokens.textMeta,
                          color: t.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Remove this update',
                  icon: const Icon(LucideIcons.x, size: 18),
                  onPressed: () => ref
                      .read(sessionProvider.notifier)
                      .removeTaskUpdate(widget.task.id, u.id),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
