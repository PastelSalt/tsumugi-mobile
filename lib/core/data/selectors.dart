import 'format.dart';
import 'models.dart';

// All derived numbers (counts, progress, states, gaps) are computed here so Home, Insights and the
// project page can never disagree. Port of the website `data/selectors.js`; selectors read a
// WorkspaceData and never mutate it.

/// Stable sort (Dart's List.sort is not stable; the website relies on stable ordering for ties).
List<T> stableSorted<T>(Iterable<T> items, int Function(T a, T b) compare) {
  final indexed = [
    for (var i = 0; i < items.length; i++) (i, items.elementAt(i)),
  ];
  indexed.sort((a, b) {
    final c = compare(a.$2, b.$2);
    return c != 0 ? c : a.$1.compareTo(b.$1);
  });
  return [for (final e in indexed) e.$2];
}

class Progress {
  const Progress(this.done, this.total);
  final int done;
  final int total;

  /// Whole-number percent, or null when there is nothing to count.
  int? get pct => total == 0 ? null : (done / total * 100).round();
}

class ProjectCounts {
  const ProjectCounts({
    required this.tasks,
    required this.milestones,
    required this.requirements,
    required this.notes,
    required this.changes,
  });
  final int tasks;
  final int milestones;
  final int requirements;
  final int notes;
  final int changes;
}

class TodayList {
  const TodayList({
    required this.overdue,
    required this.today,
    required this.doing,
    required this.doneToday,
  });
  final List<Task> overdue;
  final List<Task> today;
  final List<Task> doing;
  final List<Task> doneToday;
}

/// A task or milestone coming up, for "Up next" and Upcoming.
class UpNextItem {
  const UpNextItem.task(Task this.task) : milestone = null;
  const UpNextItem.milestone(Milestone this.milestone) : task = null;

  final Task? task;
  final Milestone? milestone;

  bool get isTask => task != null;
  String get id => task?.id ?? milestone!.id;
  String get title => task?.title ?? milestone!.title;
  String get projectId => task?.projectId ?? milestone!.projectId;
  String get due => task?.due ?? milestone!.due;
}

class Figures {
  const Figures({
    required this.dueToday,
    required this.overdue,
    required this.doing,
  });
  final int dueToday;
  final int overdue;
  final int doing;
}

class RecentItem {
  const RecentItem(this.type, this.id, this.title, this.at);
  final String type;
  final String id;
  final String title;
  final String at;
}

class RequirementLinks {
  const RequirementLinks({
    required this.tasks,
    required this.changes,
    required this.milestone,
    required this.gapTask,
  });
  final List<Task> tasks;
  final List<Change> changes;
  final Milestone? milestone;

  /// No task is linked yet.
  final bool gapTask;
}

class Coverage {
  const Coverage(this.total, this.complete, this.withGaps);
  final int total;
  final int complete;
  final int withGaps;
}

class CriteriaProgress {
  const CriteriaProgress(this.met, this.total);
  final int met;
  final int total;
}

/// An overdue task or milestone ("Task" or "Milestone").
class OverdueItem {
  const OverdueItem(this.type, this.id, this.title, this.projectId, this.due);
  final String type;
  final String id;
  final String title;
  final String projectId;
  final String due;
}

int _byDue(Task a, Task b) => (a.due ?? '9999').compareTo(b.due ?? '9999');

bool isOpen(Task t) => t.status != 'Done';
bool isOverdue(Task t) =>
    isOpen(t) && t.due != null && t.due!.compareTo(demoToday) < 0;
bool dueSoon(Task t, {int days = 7}) {
  if (!isOpen(t) || t.due == null) return false;
  final d = daysFromToday(t.due!);
  return d >= 0 && d <= days;
}

String milestoneState(Milestone m) {
  if (m.done) return 'Done';
  if (m.due.compareTo(demoToday) < 0) return 'Overdue';
  if (m.start.compareTo(demoToday) <= 0) return 'Doing';
  return 'Upcoming';
}

CriteriaProgress criteriaProgress(Requirement r) => CriteriaProgress(
  r.acceptance.where((c) => c.met).length,
  r.acceptance.length,
);

extension Selectors on WorkspaceData {
  /* ---------- Lookups ---------- */
  Project? projectById(String id) => _first(projects, (p) => p.id == id);
  Milestone? milestoneById(String id) => _first(milestones, (m) => m.id == id);
  Task? taskById(String id) => _first(tasks, (t) => t.id == id);
  Requirement? requirementById(String id) =>
      _first(requirements, (r) => r.id == id);
  Note? noteById(String id) => _first(notes, (n) => n.id == id);
  Change? changeById(String id) => _first(changes, (c) => c.id == id);

  /// Record type ("Task", "Milestone", "Requirement", "Note" or "Change") for an id, or null.
  String? recordTypeOf(String id) {
    if (taskById(id) != null) return 'Task';
    if (milestoneById(id) != null) return 'Milestone';
    if (requirementById(id) != null) return 'Requirement';
    if (noteById(id) != null) return 'Note';
    if (changeById(id) != null) return 'Change';
    return null;
  }

  List<Project> get activeProjects => [
    for (final p in projects)
      if (!p.archived) p,
  ];

  /// Items of one project, or all of them when [projectId] is null or "all".
  List<T> scoped<T>(
    List<T> list,
    String? projectId,
    String Function(T) projectOf,
  ) => projectId == null || projectId == 'all'
      ? list
      : [
          for (final i in list)
            if (projectOf(i) == projectId) i,
        ];

  List<Task> tasksIn(String? projectId) =>
      scoped(tasks, projectId, (t) => t.projectId);
  List<Milestone> milestonesIn(String? projectId) =>
      scoped(milestones, projectId, (m) => m.projectId);
  List<Requirement> requirementsIn(String? projectId) =>
      scoped(requirements, projectId, (r) => r.projectId);

  /// Pinned first, then the most recently edited. [projectId] is null or "all" for every note,
  /// "none" for notes outside any project, or a project's id.
  List<Note> notesFor([String? projectId]) => stableSorted(
    [
      for (final n in notes)
        if (projectId == null ||
            projectId == 'all' ||
            (projectId == 'none'
                ? n.projectId == null
                : n.projectId == projectId))
          n,
    ],
    (a, b) {
      if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
      return b.editedAt.compareTo(a.editedAt);
    },
  );
  List<Change> changesIn(String? projectId) =>
      scoped(changes, projectId, (c) => c.projectId);

  /* ---------- Work ---------- */
  List<Task> tasksOfMilestone(String milestoneId) => [
    for (final t in tasks)
      if (t.milestoneId == milestoneId) t,
  ];

  Progress milestoneProgress(String milestoneId) {
    final list = tasksOfMilestone(milestoneId);
    return Progress(list.where((t) => t.status == 'Done').length, list.length);
  }

  Progress projectProgress(String projectId) {
    final list = tasks.where((t) => t.projectId == projectId).toList();
    return Progress(list.where((t) => t.status == 'Done').length, list.length);
  }

  /// "At risk" when any task of the project is overdue, otherwise "On track".
  String projectHealth(String projectId) =>
      tasks.any((t) => t.projectId == projectId && isOverdue(t))
      ? 'At risk'
      : 'On track';

  ProjectCounts projectCounts(String projectId) => ProjectCounts(
    tasks: tasks.where((i) => i.projectId == projectId).length,
    milestones: milestones.where((i) => i.projectId == projectId).length,
    requirements: requirements.where((i) => i.projectId == projectId).length,
    notes: notes.where((i) => i.projectId == projectId).length,
    changes: changes.where((i) => i.projectId == projectId).length,
  );

  Milestone? nextMilestone(String projectId) {
    final open = [
      for (final m in milestones)
        if (m.projectId == projectId && !m.done) m,
    ];
    final sorted = stableSorted(open, (a, b) => a.due.compareTo(b.due));
    return sorted.isEmpty ? null : sorted.first;
  }

  /* ---------- Home and Tasks horizons ---------- */
  TodayList todayList([String? projectId]) {
    final all = tasksIn(projectId);
    final open = all.where(isOpen).toList();
    return TodayList(
      overdue: stableSorted(open.where(isOverdue), _byDue),
      today: [
        for (final t in open)
          if (t.due == demoToday) t,
      ],
      doing: stableSorted(
        open.where(
          (t) =>
              t.status == 'Doing' &&
              (t.due == null || t.due!.compareTo(demoToday) > 0),
        ),
        _byDue,
      ),
      doneToday: [
        for (final t in all)
          if (t.status == 'Done' && t.due == demoToday) t,
      ],
    );
  }

  /// Tasks and milestones due after today, within [days], as one list sorted by due date.
  List<UpNextItem> upNext([int days = 7, String? projectId]) {
    bool within(String? due) {
      if (due == null) return false;
      final d = daysFromToday(due);
      return d > 0 && d <= days;
    }

    final items = <UpNextItem>[
      for (final t in tasksIn(projectId))
        if (isOpen(t) && within(t.due)) UpNextItem.task(t),
      for (final m in milestonesIn(projectId))
        if (!m.done && within(m.due)) UpNextItem.milestone(m),
    ];
    return stableSorted(items, (a, b) => a.due.compareTo(b.due));
  }

  Figures figures() {
    final open = tasks.where(isOpen).toList();
    return Figures(
      dueToday: open.where((t) => t.due == demoToday).length,
      overdue: open.where(isOverdue).length,
      doing: open.where((t) => t.status == 'Doing').length,
    );
  }

  List<Project> recentProjects([int limit = 4]) {
    final sorted = stableSorted(
      activeProjects,
      (a, b) => b.lastOpenedAt.compareTo(a.lastOpenedAt),
    );
    return sorted.take(limit).toList();
  }

  List<RecentItem> recents([int limit = 6]) {
    final items = [
      for (final p in activeProjects)
        RecentItem('Project', p.id, p.name, p.lastOpenedAt),
      for (final n in notes) RecentItem('Note', n.id, n.title, n.editedAt),
      for (final c in changes) RecentItem('Change', c.id, c.summary, c.at),
    ];
    return stableSorted(
      items,
      (a, b) => b.at.compareTo(a.at),
    ).take(limit).toList();
  }

  /* ---------- Specs ---------- */
  RequirementLinks requirementLinks(Requirement req) {
    final linkedTasks = [
      for (final t in tasks)
        if (t.requirementIds.contains(req.id)) t,
    ];
    final linkedChanges = [
      for (final c in changes)
        if (c.requirementIds.contains(req.id)) c,
    ];
    return RequirementLinks(
      tasks: linkedTasks,
      changes: linkedChanges,
      milestone: req.milestoneId == null
          ? null
          : milestoneById(req.milestoneId!),
      gapTask: linkedTasks.isEmpty,
    );
  }

  /// Complete means Met and verified; a gap is a requirement with no task (website definition).
  Coverage coverage([String? projectId]) {
    final list = requirementsIn(projectId);
    final complete = list.where((r) => r.status == 'Met' && r.verified).length;
    final withGaps = list.where((r) => requirementLinks(r).gapTask).length;
    return Coverage(list.length, complete, withGaps);
  }

  List<OverdueItem> overdueRecords([String? projectId]) => [
    for (final t in tasksIn(projectId))
      if (isOverdue(t)) OverdueItem('Task', t.id, t.title, t.projectId, t.due!),
    for (final m in milestonesIn(projectId))
      if (milestoneState(m) == 'Overdue')
        OverdueItem('Milestone', m.id, m.title, m.projectId, m.due),
  ];

  /* ---------- Planning ---------- */
  /// The tasks that must still be finished first.
  List<Task> waitingOn(Task task) => [
    for (final id in task.prerequisiteIds)
      if (taskById(id) case final other? when other.status != 'Done') other,
  ];

  /// Whether task [from] needs [target], directly or through other tasks.
  bool dependsOn(String from, String target) {
    final seen = <String>{};
    final waiting = [from];
    while (waiting.isNotEmpty) {
      for (final id
          in taskById(waiting.removeLast())?.prerequisiteIds ??
              const <String>[]) {
        if (id == target) return true;
        if (seen.add(id)) waiting.add(id);
      }
    }
    return false;
  }

  /// Tasks [task] may be told to wait for: same project, not itself, not picked yet, and no loop.
  List<Task> pickable(Task task) => [
    for (final t in tasks)
      if (t.projectId == task.projectId &&
          t.id != task.id &&
          !task.prerequisiteIds.contains(t.id) &&
          !dependsOn(t.id, task.id))
        t,
  ];

  /// Open tasks and milestones of one project due from today on, soonest first.
  List<UpNextItem> nextDeadlines(String projectId, [int count = 5]) {
    final items = <UpNextItem>[
      for (final t in tasksIn(projectId))
        if (isOpen(t) && t.due != null && t.due!.compareTo(demoToday) >= 0)
          UpNextItem.task(t),
      for (final m in milestonesIn(projectId))
        if (!m.done && m.due.compareTo(demoToday) >= 0) UpNextItem.milestone(m),
    ];
    return stableSorted(
      items,
      (a, b) => a.due.compareTo(b.due),
    ).take(count).toList();
  }

  /// Open tasks due after the project's end date.
  List<Task> pastEnd(Project project) => [
    for (final t in tasks)
      if (t.projectId == project.id &&
          isOpen(t) &&
          t.due != null &&
          project.end.isNotEmpty &&
          t.due!.compareTo(project.end) > 0)
        t,
  ];

  /* ---------- Links ---------- */

  /// In-app location of a record (website `recordHref`), expressed as a route path with query.
  String recordHref(String type, String id) {
    switch (type) {
      case 'Project':
        return '/projects/$id';
      case 'Task':
        return '/tasks?select=$id';
      case 'Note':
        return noteById(id) == null ? '/home' : '/notes/$id';
      case 'Requirement':
        final r = requirementById(id);
        return r == null
            ? '/home'
            : '/projects/${r.projectId}?view=specs&select=$id';
      case 'Milestone':
        final m = milestoneById(id);
        return m == null
            ? '/home'
            : '/projects/${m.projectId}?view=work&select=$id';
      case 'Change':
        final c = changeById(id);
        return c == null
            ? '/home'
            : '/projects/${c.projectId}?view=history&select=$id';
    }
    return '/home';
  }

  String recordTitle(String type, String id) =>
      switch (type) {
        'Project' => projectById(id)?.name,
        'Task' => taskById(id)?.title,
        'Milestone' => milestoneById(id)?.title,
        'Requirement' => requirementById(id)?.title,
        'Note' => noteById(id)?.title,
        'Change' => changeById(id)?.summary,
        _ => null,
      } ??
      id;
}

T? _first<T>(List<T> list, bool Function(T) test) {
  for (final item in list) {
    if (test(item)) return item;
  }
  return null;
}
