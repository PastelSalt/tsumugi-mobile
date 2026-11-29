import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/data/format.dart';
import '../../core/data/selectors.dart';
import '../../core/data/status.dart';
import '../../core/data/workspace_store.dart';
import '../../core/theme/tokens.dart';
import 'badges.dart';
import 'layout.dart';
import 'linked_text.dart';
import 'preview_sheet.dart';
import 'records.dart';
import 'task_actions.dart';
import 'task_planning.dart';

/// Opens a record from anywhere (relation chips, search, links between records).
/// A project or a note opens its page; every other record opens its detail sheet over the screen.
void openRecord(BuildContext context, String type, String id) {
  if (type == 'Project') {
    GoRouter.of(context).go('/projects/$id');
  } else if (type == 'Note') {
    GoRouter.of(context).go('/notes/$id');
  } else {
    showRecordSheet(context, type, id);
  }
}

/// The detail panel for one record. Shown in a draggable sheet on phones and docked beside the
/// list on wide screens.
Widget recordPanel(String type, String id) {
  switch (type) {
    case 'Task':
      return TaskPanel(taskId: id);
    case 'Milestone':
      return MilestonePanel(milestoneId: id);
    case 'Requirement':
      return RequirementPanel(requirementId: id);
    case 'Change':
      return ChangePanel(changeId: id);
  }
  return const _NotFoundPanel();
}

/// Draggable detail sheet (replaces the website's side panel) for one record.
Future<void> showRecordSheet(BuildContext context, String type, String id) {
  return showDetailSheet(context, (context) => recordPanel(type, id));
}

/// Generic draggable sheet: starts at 60% height and can be pulled up to nearly full screen.
Future<void> showDetailSheet(BuildContext context, WidgetBuilder builder) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetContext) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.6,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      builder: (context, controller) => SingleChildScrollView(
        controller: controller,
        padding: const EdgeInsets.fromLTRB(
          AppTokens.space5,
          0,
          AppTokens.space5,
          AppTokens.space6,
        ),
        child: builder(sheetContext),
      ),
    ),
  );
}

/// Header (kicker and title), action buttons, then the body, for one record sheet.
class DetailPanel extends StatelessWidget {
  const DetailPanel({
    super.key,
    required this.title,
    required this.kicker,
    this.actions = const [],
    required this.children,
  });

  final String title;
  final String kicker;
  final List<Widget> actions;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          kicker,
          style: TextStyle(
            fontSize: AppTokens.textMeta,
            color: t.muted,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Semantics(header: true, child: Text(title, style: text.titleLarge)),
        if (actions.isNotEmpty) ...[
          const SizedBox(height: AppTokens.space3),
          Wrap(
            spacing: AppTokens.space2,
            runSpacing: AppTokens.space2,
            children: actions,
          ),
        ],
        const SizedBox(height: AppTokens.space4),
        for (final child in children) ...[
          child,
          const SizedBox(height: AppTokens.space4),
        ],
      ],
    );
  }
}

class _NotFoundPanel extends StatelessWidget {
  const _NotFoundPanel();

  @override
  Widget build(BuildContext context) => const DetailPanel(
    title: 'Record not found',
    kicker: 'Not found',
    children: [Text('It may have been removed, or the link is wrong.')],
  );
}

Widget _chips(List<Widget> items) => Wrap(
  spacing: AppTokens.space2,
  runSpacing: AppTokens.space2,
  children: items,
);

class TaskPanel extends ConsumerWidget {
  const TaskPanel({super.key, required this.taskId});
  final String taskId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(workspaceDataProvider);
    final task = data.taskById(taskId);
    if (task == null) return const _NotFoundPanel();
    final milestone = task.milestoneId == null
        ? null
        : data.milestoneById(task.milestoneId!);
    final project = data.projectById(task.projectId);
    final t = context.tokens;
    return DetailPanel(
      title: task.title,
      kicker: 'Task · ${project?.name ?? ''}',
      actions: [
        FilledButton(
          onPressed: () => TaskActions(context, ref).toggleComplete(task),
          child: Text(task.status == 'Done' ? 'Reopen' : 'Mark done'),
        ),
        OutlinedButton(
          onPressed: () => TaskActions(context, ref).edit(task),
          child: const Text('Edit task'),
        ),
        OutlinedButton(
          onPressed: () => TaskActions(context, ref).showMenu(task),
          child: const Text('Change status'),
        ),
        OutlinedButton(
          onPressed: () => TaskActions(context, ref).toggleBlocked(task),
          child: Text(task.blocked ? 'Unblock' : 'Mark blocked'),
        ),
      ],
      children: [
        _chips([
          StatusBadge(StatusDomain.work, task.status),
          if (task.blocked) const Flag('Blocked'),
          if (task.priority == 'high')
            const Flag('High', label: 'High priority'),
        ]),
        if (task.notes.isNotEmpty) LinkedText(task.notes),
        TaskLink(task: task),
        Fields(
          items: [
            ('Due', DueLabel(due: task.due, done: task.status == 'Done')),
            ('Milestone', Text(milestone?.title ?? 'None')),
          ],
        ),
        StartDate(task: task),
        WaitsOn(task: task),
        if (task.subtasks.isNotEmpty)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Subtasks', style: Theme.of(context).textTheme.titleMedium),
              for (final (i, s) in task.subtasks.indexed)
                InkWell(
                  onTap: () => TaskActions(context, ref).toggleSubtask(task, i),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: AppTokens.minTarget,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          s.done ? LucideIcons.check : LucideIcons.circle,
                          size: 18,
                          semanticLabel: s.done ? 'Done' : 'Not done',
                          color: s.done ? t.green : t.muted,
                        ),
                        const SizedBox(width: 10),
                        Expanded(child: Text(s.text)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        TaskUpdates(key: ValueKey('updates-${task.id}'), task: task),
        LensBlock(
          why: [
            RelationChip(type: 'Project', id: task.projectId),
            if (milestone != null)
              RelationChip(type: 'Milestone', id: milestone.id),
            for (final id in task.requirementIds)
              RelationChip(
                type: 'Requirement',
                id: id,
                label: data.requirementById(id)?.label ?? id,
              ),
          ],
          becomes: [
            for (final id in task.changeIds)
              RelationChip(type: 'Change', id: id),
          ],
          emptyWhy: 'Not linked to a requirement yet.',
          emptyBecomes: 'No changes yet.',
        ),
        if (task.session)
          const _Note(
            'Added for this session only. It disappears when you restart the app.',
          ),
      ],
    );
  }
}

class MilestonePanel extends ConsumerWidget {
  const MilestonePanel({super.key, required this.milestoneId});
  final String milestoneId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(workspaceDataProvider);
    final m = data.milestoneById(milestoneId);
    if (m == null) return const _NotFoundPanel();
    final state = milestoneState(m);
    final tasks = data.tasksOfMilestone(m.id);
    final after = m.afterId == null ? null : data.milestoneById(m.afterId!);
    return DetailPanel(
      title: m.title,
      kicker: 'Milestone · ${data.projectById(m.projectId)?.name ?? ''}',
      actions: const [
        PreviewAction(label: 'Edit milestone', primary: true),
        PreviewAction(label: 'Mark done'),
      ],
      children: [
        _chips([
          StatusBadge(StatusDomain.derived, state),
          if (m.blocked) const Flag('Blocked'),
        ]),
        Text(m.description),
        Fields(
          items: [
            ('Starts', Text(formatDate(m.start))),
            ('Due', DueLabel(due: m.due, done: state == 'Done')),
            ('After', after == null ? null : Text(after.title)),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Tasks', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            if (tasks.isEmpty)
              Text(
                'No tasks yet.',
                style: TextStyle(color: context.tokens.muted),
              )
            else
              _chips([
                for (final t in tasks) RelationChip(type: 'Task', id: t.id),
              ]),
          ],
        ),
      ],
    );
  }
}

class RequirementPanel extends ConsumerWidget {
  const RequirementPanel({super.key, required this.requirementId});
  final String requirementId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(workspaceDataProvider);
    final r = data.requirementById(requirementId);
    if (r == null) return const _NotFoundPanel();
    final links = data.requirementLinks(r);
    final t = context.tokens;
    return DetailPanel(
      title: r.title,
      kicker: '${r.label} · ${data.projectById(r.projectId)?.name ?? ''}',
      actions: const [
        PreviewAction(label: 'Mark met', primary: true),
        PreviewAction(label: 'Mark verified'),
        PreviewAction(label: 'Link work'),
      ],
      children: [
        _chips([
          StatusBadge(StatusDomain.requirement, r.status),
          if (r.verified) const Flag('Verified'),
          TonePill(label: r.type, tone: StatusTone.neutral, quiet: true),
        ]),
        Text(r.description),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Acceptance criteria',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (r.acceptance.isEmpty)
              const Text(
                'No acceptance criteria defined. Add at least one before this can be marked met.',
              )
            else
              for (final c in r.acceptance)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Icon(
                        c.met ? LucideIcons.check : LucideIcons.circle,
                        size: 16,
                        semanticLabel: c.met ? 'Met' : 'Not met',
                        color: c.met ? t.green : t.muted,
                      ),
                      const SizedBox(width: 8),
                      Expanded(child: Text(c.text)),
                    ],
                  ),
                ),
          ],
        ),
        LensBlock(
          why: [
            RelationChip(type: 'Project', id: r.projectId),
            if (links.milestone != null)
              RelationChip(type: 'Milestone', id: links.milestone!.id),
          ],
          becomes: [
            for (final task in links.tasks)
              RelationChip(type: 'Task', id: task.id),
          ],
          emptyWhy: 'Linked to the project objective.',
          emptyBecomes: 'No work yet.',
        ),
        if (links.gapTask)
          _chips(const [
            TonePill(
              label: 'No task yet',
              tone: StatusTone.warning,
              quiet: true,
            ),
          ]),
      ],
    );
  }
}

class ChangePanel extends ConsumerWidget {
  const ChangePanel({super.key, required this.changeId});
  final String changeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(workspaceDataProvider);
    final c = data.changeById(changeId);
    if (c == null) return const _NotFoundPanel();
    return DetailPanel(
      title: c.summary,
      kicker: 'Change · ${data.projectById(c.projectId)?.name ?? ''}',
      actions: [
        PreviewAction(
          label: c.reviewed ? 'Mark not reviewed' : 'Mark reviewed',
          primary: true,
        ),
      ],
      children: [
        _chips([
          c.reviewed
              ? const Flag('Reviewed')
              : const StatusBadge(StatusDomain.change, 'Recorded'),
        ]),
        Fields(
          items: [
            ('When', Text(c.at.replaceFirst('T', ' ').substring(0, 16))),
            (
              'Affected',
              Text(
                '${c.recordType}: ${data.recordTitle(c.recordType, c.recordId)}',
              ),
            ),
          ],
        ),
        LensBlock(
          why: [
            for (final id in c.taskIds) RelationChip(type: 'Task', id: id),
            for (final id in c.requirementIds)
              RelationChip(
                type: 'Requirement',
                id: id,
                label: data.requirementById(id)?.label ?? id,
              ),
          ],
          becomes: [RelationChip(type: c.recordType, id: c.recordId)],
          emptyWhy: 'No linked work.',
        ),
      ],
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      padding: const EdgeInsets.all(AppTokens.space3),
      decoration: BoxDecoration(
        color: t.blueSoft,
        borderRadius: BorderRadius.circular(AppTokens.radiusSm),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: AppTokens.textMeta, color: t.infoText),
      ),
    );
  }
}
