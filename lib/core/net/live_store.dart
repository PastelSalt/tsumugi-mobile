import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/format.dart';
import '../data/models.dart';
import 'api_client.dart';

/// The signed-in person's workspace as the server last sent it. While this is non-null the whole app reads it instead
/// of the bundled sample data (`workspaceDataProvider` in `workspace_store.dart`). The demo never sets it.
class LiveState {
  const LiveState({required this.fixtures, required this.today});

  final Fixtures fixtures;

  /// The server's "today" in the account's time zone.
  final String today;
}

class LiveNotifier extends Notifier<LiveState?> {
  @override
  LiveState? build() => null;

  /// Rises each time the workspace is left, so an answer that arrives afterwards is dropped.
  int _left = 0;

  /// Loads the whole workspace in one request (plus the project templates) and makes it the app's data.
  Future<void> load() async {
    final before = _left;
    final api = ref.read(apiClientProvider);
    final results = await Future.wait([
      api.get('/workspace/snapshot'),
      api.get('/templates'),
    ]);
    if (before != _left) return;
    final Fixtures fixtures;
    final String today;
    try {
      final snapshot = results[0].map;
      fixtures = Fixtures.fromApi(snapshot, results[1].list);
      today = snapshot['today'] as String;
    } catch (_) {
      throw unreadableAnswer;
    }
    setClock(today);
    state = LiveState(fixtures: fixtures, today: today);
  }

  /// Puts a saved note into the list without downloading the whole workspace again.
  void putNote(Note saved) {
    final current = state;
    if (current == null) return;
    final d = current.fixtures.data;
    state = LiveState(
      today: current.today,
      fixtures: Fixtures(
        templates: current.fixtures.templates,
        data: WorkspaceData(
          projects: d.projects,
          milestones: d.milestones,
          tasks: d.tasks,
          requirements: d.requirements,
          notes: [
            for (final n in d.notes) n.id == saved.id ? saved.withoutBody() : n,
          ],
          changes: d.changes,
        ),
      ),
    );
  }

  /// Reloads after a write. Failures keep what is on screen.
  Future<void> refresh() async {
    try {
      await load();
    } on ApiError {
      // The change itself succeeded; the next refresh will catch up.
    }
  }

  /// Back to the demo's fixed clock and bundled data (sign-out, or entering the demo).
  void clear() {
    _left++;
    resetClock();
    state = null;
  }
}

final liveProvider = NotifierProvider<LiveNotifier, LiveState?>(
  LiveNotifier.new,
);

/// A message to show the person (a failed save, for example). The app shell shows it as a snack bar and clears it.
class LiveErrorNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void report(Object error) {
    state = error is ApiError
        ? error.message
        : 'Something went wrong. Please try again.';
  }

  void clear() => state = null;
}

final liveErrorProvider = NotifierProvider<LiveErrorNotifier, String?>(
  LiveErrorNotifier.new,
);

/// Writes to the server. Kept apart from the in-memory overlay so the overlay code stays simple.
class LiveGateway {
  LiveGateway(this.ref);
  final Ref ref;

  ApiClient get _api => ref.read(apiClientProvider);

  Future<Map<String, dynamic>> patchTask(
    String id,
    Map<String, Object?> patch,
  ) async => (await _api.patch('/tasks/$id', body: patch)).map;

  Future<Map<String, dynamic>> createTask({
    required String projectId,
    required String title,
    String priority = 'normal',
    String? due,
  }) async => (await _api.post(
    '/tasks',
    body: {
      'projectId': projectId,
      'title': title,
      'priority': priority,
      'due': ?due,
    },
  )).map;

  Future<void> deleteTask(String id) => _api.delete('/tasks/$id');

  Future<void> restoreTask(String id) => _api.post('/tasks/$id/restore');

  Future<String> createProject({
    required String name,
    required String templateKind,
  }) async =>
      (await _api.post(
            '/projects',
            body: {'name': name, 'templateKind': templateKind},
          )).map['id']
          as String;

  Future<void> addUpdate(String taskId, String body) =>
      _api.post('/tasks/$taskId/updates', body: {'body': body});

  Future<void> removeUpdate(String taskId, String updateId) =>
      _api.delete('/tasks/$taskId/updates/$updateId');

  /// One note with its text.
  Future<Note> getNote(String id) async =>
      Note.fromJson((await _api.get('/notes/$id')).map);

  Future<String> createNote({String? projectId}) async =>
      (await _api.post('/notes', body: {'projectId': ?projectId})).map['id']
          as String;

  /// Saves changes and updates the list. A title or text change needs [baseRevision].
  Future<Note> patchNote(String id, Map<String, Object?> patch) async {
    final saved = Note.fromJson(
      (await _api.patch('/notes/$id', body: patch)).map,
    );
    ref.read(liveProvider.notifier).putNote(saved);
    return saved;
  }

  Future<void> deleteNote(String id) => _api.delete('/notes/$id');

  Future<void> restoreNote(String id) => _api.post('/trash/note/$id/restore');

  Future<void> refresh() => ref.read(liveProvider.notifier).refresh();
}

final liveGatewayProvider = Provider<LiveGateway>(LiveGateway.new);
