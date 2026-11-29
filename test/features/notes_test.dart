// Notes (the website's PLAN-E-01): the list, the editor with autosave, and deleting with Undo, in the demo
// and signed in against the in-memory server.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:tsumugi_mobile/app/app.dart';
import 'package:tsumugi_mobile/core/data/autosave.dart';
import 'package:tsumugi_mobile/core/data/format.dart';
import 'package:tsumugi_mobile/core/data/selectors.dart';
import 'package:tsumugi_mobile/core/data/workspace_store.dart';
import 'package:tsumugi_mobile/core/net/auth_state.dart';

import '../support/fake_api.dart';
import '../support/fixtures.dart';

Future<(GoRouter, ProviderContainer)> _app(
  WidgetTester tester,
  String location, {
  SampleServer? server,
}) async {
  tester.view.physicalSize = const Size(1080, 4200);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  addTearDown(resetClock);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...fixtureOverrides(),
        if (server != null) ...serverOverrides(server),
      ],
      child: TsumugiApp(initialLocation: server == null ? location : '/'),
    ),
  );
  await tester.pumpAndSettle();
  final context = tester.element(find.byType(Scaffold).first);
  final router = GoRouter.of(context);
  final container = ProviderScope.containerOf(context);
  if (server != null) {
    // The fake server answers on the test's clock, so pump while signing in.
    final signingIn = container
        .read(authProvider.notifier)
        .login('a@b.co', 'x');
    await tester.pumpAndSettle();
    await signingIn;
    router.go(location);
    await tester.pumpAndSettle();
  }
  return (router, container);
}

Finder get _text => find.widgetWithText(TextField, 'Text');

void main() {
  group('Notes in the demo', () {
    testWidgets('lists every note, pinned first, and filters by project', (
      tester,
    ) async {
      final (router, _) = await _app(tester, '/notes');
      expect(find.text('Opening brief'), findsOneWidget);
      expect(find.text('Ideas for later'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Opening brief')).dy,
        lessThan(tester.getTopLeft(find.text('Ideas for later')).dy),
      );
      router.go('/notes?project=none');
      await tester.pumpAndSettle();
      expect(find.text('Opening brief'), findsNothing);
      expect(find.text('Ideas for later'), findsOneWidget);
    });

    testWidgets('typing is kept for the visit, saved after a pause', (
      tester,
    ) async {
      final (router, container) = await _app(tester, '/notes/n-brief');
      expect(find.text('Saved until you close the app'), findsOneWidget);
      await tester.enterText(_text, 'Rewritten on the phone');
      await tester.pump();
      expect(find.text('Not saved yet'), findsOneWidget);
      await tester.pump(saveDelay);
      await tester.pumpAndSettle();
      expect(find.text('Saved until you close the app'), findsOneWidget);
      expect(
        container.read(workspaceDataProvider).noteById('n-brief')!.body,
        'Rewritten on the phone',
      );
      router.go('/notes');
      await tester.pumpAndSettle();
      expect(find.text('Rewritten on the phone'), findsOneWidget);
    });

    testWidgets('leaving before the pause still saves', (tester) async {
      final (router, container) = await _app(tester, '/notes/n-week');
      await tester.enterText(_text, 'Quick change');
      router.go('/notes'); // back to the list, before the pause has passed
      await tester.pumpAndSettle();
      expect(
        container.read(workspaceDataProvider).noteById('n-week')!.body,
        'Quick change',
      );
    });

    testWidgets('Preview renders the Markdown; the project can be changed', (
      tester,
    ) async {
      final (_, container) = await _app(tester, '/notes/n-brief');
      await tester.tap(find.text('Preview'));
      await tester.pumpAndSettle();
      expect(find.text('Open questions'), findsOneWidget);
      expect(find.textContaining('## Overview'), findsNothing);
      await tester.tap(find.text('Project Garden'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('No project').last);
      await tester.pumpAndSettle();
      expect(
        container.read(workspaceDataProvider).noteById('n-brief')!.projectId,
        isNull,
      );
    });

    testWidgets('New note opens an empty note; Delete offers Undo', (
      tester,
    ) async {
      final (router, container) = await _app(tester, '/notes');
      await tester.tap(find.text('New note'));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, startsWith('/notes/s-n'));
      expect(container.read(workspaceDataProvider).notes, hasLength(9));
      await tester.tap(find.byTooltip('Delete note'));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, '/notes');
      expect(container.read(workspaceDataProvider).notes, hasLength(8));
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(container.read(workspaceDataProvider).notes, hasLength(9));
    });

    testWidgets('an unknown note says so', (tester) async {
      await _app(tester, '/notes/nope');
      expect(find.text('Note not found'), findsOneWidget);
    });

    test('undoing a task change does not take back writing in notes', () {
      final c = ProviderContainer(overrides: fixtureOverrides());
      addTearDown(c.dispose);
      final session = c.read(sessionProvider.notifier);
      session.setTaskStatus('t1', 'Done');
      session.editDemoNote('n-week', (n) => n.copyWith(body: 'Written after'));
      session.undo();
      final data = c.read(workspaceDataProvider);
      expect(data.taskById('t1')!.status, 'Doing');
      expect(data.noteById('n-week')!.body, 'Written after');
    });
  });

  group('Notes signed in', () {
    testWidgets('loads the text on opening and saves it with its revision', (
      tester,
    ) async {
      final server = SampleServer();
      final id = server.notes.first['id'] as String;
      server.noteBodies[id] = 'Text from the server';
      await _app(tester, '/notes/$id', server: server);
      expect(find.text('Text from the server'), findsOneWidget);
      await tester.enterText(_text, 'Changed here');
      await tester.pump(saveDelay);
      await tester.pumpAndSettle();
      expect(find.text('Saved'), findsOneWidget);
      expect(server.noteBodies[id], 'Changed here');
      final patch = server.adapter.requests.lastWhere(
        (r) => r.method == 'PATCH' && r.path == '/notes/$id',
      );
      expect(patch.data, containsPair('baseRevision', 1));
    });

    testWidgets('a change made elsewhere is offered, not overwritten', (
      tester,
    ) async {
      final server = SampleServer();
      final note = server.notes.first;
      final id = note['id'] as String;
      server.noteBodies[id] = 'First';
      await _app(tester, '/notes/$id', server: server);
      server.noteBodies[id] = 'Written on the computer';
      note['revision'] = 5;
      await tester.enterText(_text, 'Written on the phone');
      await tester.pump(saveDelay);
      await tester.pumpAndSettle();
      expect(find.textContaining('changed somewhere else'), findsOneWidget);
      expect(server.noteBodies[id], 'Written on the computer');
      await tester.tap(find.text('Keep mine'));
      await tester.pumpAndSettle();
      expect(server.noteBodies[id], 'Written on the phone');
      expect(find.text('Saved'), findsOneWidget);
    });
  });
}
