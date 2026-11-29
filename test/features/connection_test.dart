// Connecting to a real, sometimes sleeping, server (website repo docs/PLAN-D-02.md section 3).
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tsumugi_mobile/app/app.dart';
import 'package:tsumugi_mobile/core/data/autosave.dart';
import 'package:tsumugi_mobile/core/net/api_client.dart';
import 'package:tsumugi_mobile/core/net/auth_state.dart';
import 'package:tsumugi_mobile/core/net/live_store.dart';
import 'package:tsumugi_mobile/core/net/session_cookie_store.dart';

import '../support/fake_api.dart';
import '../support/fixtures.dart';

Future<(ProviderContainer, InMemoryCookieStore)> _saved(
  SampleServer server,
) async {
  final cookies = InMemoryCookieStore();
  await cookies.write('saved');
  final c = ProviderContainer(
    overrides: [
      ...fixtureOverrides(),
      ...serverOverrides(server, cookies: cookies),
    ],
  );
  addTearDown(c.dispose);
  return (c, cookies);
}

void main() {
  group('Requests', () {
    test(
      'a read is tried once more when the server is not up; a change never is',
      () async {
        var reads = 0;
        final adapter = FakeAdapter((o) {
          if (o.method == 'GET') {
            return ++reads == 1 ? const Reply(503) : Reply.ok({'ok': true});
          }
          return const Reply(502);
        });
        final client = fakeClient(adapter);
        expect((await client.get('/me')).map['ok'], true);
        expect(adapter.requests, hasLength(2));

        adapter.requests.clear();
        await expectLater(
          client.post('/tasks', body: {'title': 'x'}),
          throwsA(
            isA<ApiError>()
                .having((e) => e.code, 'code', 'network')
                .having((e) => e.message, 'message', contains('confirm')),
          ),
        );
        expect(
          adapter.requests,
          hasLength(1),
          reason: 'a create must not repeat',
        );
      },
    );

    test('a change that gets no answer is reported as not confirmed', () async {
      final adapter = FakeAdapter((o) => const Reply(0));
      await expectLater(
        fakeClient(adapter).patch('/tasks/1', body: {}),
        throwsA(
          isA<ApiError>().having(
            (e) => e.message,
            'message',
            contains('saved'),
          ),
        ),
      );
      expect(adapter.requests, hasLength(1));
    });

    test('a slow answer is announced, then cleared', () async {
      final answer = Completer<void>();
      final adapter = FakeAdapter((o) => Reply.ok({}))
        ..hold = (_) => answer.future;
      final client = fakeClient(adapter, slowAfter: Duration.zero);
      final seen = <bool>[];
      client.onSlowChanged = seen.add;
      final request = client.get('/me');
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(seen, [true]);
      answer.complete();
      await request;
      expect(seen, [true, false]);
    });

    test('release builds default to the live server over https', () {
      expect(liveApiBase, startsWith('https://'));
      expect(liveApiBase, endsWith('/api/v1'));
    });
  });

  group('A saved session', () {
    test(
      'is kept when the server cannot be reached, and resumes on the next try',
      () async {
        final server = SampleServer()..signedIn = true;
        server.override = (o) => const Reply(0);
        final (c, cookies) = await _saved(server);
        await c.read(authProvider.notifier).bootstrap();
        expect(c.read(authProvider).status, AuthStatus.unreachable);
        expect(c.read(authProvider).problem, contains('Check your connection'));
        expect(await cookies.read(), 'saved');

        server.override = null;
        await c.read(authProvider.notifier).reconnect();
        expect(c.read(authProvider).isSignedIn, isTrue);
        expect(c.read(liveProvider), isNotNull);
      },
    );

    test(
      'is kept when the answer cannot be read, with a word about updating',
      () async {
        final server = SampleServer()..signedIn = true;
        server.override = (o) => o.path == '/workspace/snapshot'
            ? Reply.ok({'unexpected': true})
            : null;
        final (c, cookies) = await _saved(server);
        await c.read(authProvider.notifier).bootstrap();
        expect(c.read(authProvider).status, AuthStatus.unreachable);
        expect(c.read(authProvider).problem, contains('Update Tsumugi'));
        expect(await cookies.read(), 'saved');
      },
    );

    test('is forgotten only when the server says it has ended', () async {
      final (c, cookies) = await _saved(SampleServer());
      await c.read(authProvider.notifier).bootstrap();
      expect(c.read(authProvider).status, AuthStatus.signedOut);
      expect(await cookies.read(), isNull);
    });

    test(
      'a check that finishes after the person chose the demo changes nothing',
      () async {
        final server = SampleServer()..signedIn = true;
        final answer = Completer<void>();
        server.adapter.hold = (o) =>
            o.path == '/workspace/snapshot' ? answer.future : Future.value();
        final (c, _) = await _saved(server);
        final launch = c.read(authProvider.notifier).bootstrap();
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(c.read(authProvider).status, AuthStatus.connecting);

        c.read(authProvider.notifier).enterDemo();
        answer.complete();
        await launch;
        expect(c.read(authProvider).status, AuthStatus.demo);
        expect(
          c.read(liveProvider),
          isNull,
          reason: 'no account data in the demo',
        );
      },
    );

    testWidgets('Welcome offers to try again or sign out, and the demo', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final server = SampleServer()..signedIn = true;
      server.override = (o) => const Reply(0);
      final cookies = InMemoryCookieStore();
      await cookies.write('saved');
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...fixtureOverrides(),
            ...serverOverrides(server, cookies: cookies),
          ],
          child: const TsumugiApp(),
        ),
      );
      final container = ProviderScope.containerOf(
        tester.element(find.byType(Scaffold).first),
      );
      // Not awaited: inside a widget test time only passes while pumping.
      unawaited(container.read(authProvider.notifier).bootstrap());
      await tester.pumpAndSettle();
      expect(find.text('Try again'), findsOneWidget);
      expect(find.text('Sign out'), findsOneWidget);
      expect(find.text('Continue as demo user'), findsOneWidget);

      server.override = null;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(container.read(authProvider).isSignedIn, isTrue);
      expect(find.text('Try again'), findsNothing);
    });
  });

  testWidgets('a long wait says the server is waking, without blocking', (
    tester,
  ) async {
    final answer = Completer<void>();
    final server = SampleServer();
    server.adapter.hold = (_) => answer.future;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [...fixtureOverrides(), ...serverOverrides(server)],
        child: const TsumugiApp(),
      ),
    );
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(Scaffold).first),
    );
    container.read(authProvider);
    var done = false;
    unawaited(
      container
          .read(apiClientProvider)
          .get('/health')
          .then((_) => done = true, onError: (_) => done = true),
    );
    await tester.pump(const Duration(seconds: 6));
    expect(find.textContaining('Waking the server'), findsOneWidget);
    answer.complete();
    await tester.pumpAndSettle();
    expect(done, isTrue);
    expect(find.textContaining('Waking the server'), findsNothing);
  });

  group('Note saving', () {
    test(
      'a save whose answer was lost is not reported as someone else’s change',
      () async {
        final saves = <(String, int)>[];
        var call = 0;
        late NoteAutosave autosave;
        final states = <SaveState>[];
        autosave = NoteAutosave(
          initial: const NoteText('Plan', 'a', 1),
          delay: const Duration(hours: 1),
          report: (s, _) => states.add(s),
          save: (title, body, revision) async {
            saves.add((body, revision));
            switch (++call) {
              case 1:
                throw StateError(
                  'answer lost',
                ); // the server stored "ab" as revision 2
              case 2:
                throw const NoteConflict(NoteText('Plan', 'ab', 2));
              default:
                return revision + 1;
            }
          },
        );
        autosave.change(body: 'ab');
        expect(await autosave.flush(), isFalse);
        autosave.change(body: 'abc');
        expect(await autosave.flush(), isTrue);
        expect(saves, [('ab', 1), ('abc', 1), ('abc', 2)]);
        expect(states, isNot(contains(SaveState.conflict)));
        autosave.cancel();
      },
    );

    test('a different text from elsewhere is still a conflict', () async {
      var call = 0;
      final autosave = NoteAutosave(
        initial: const NoteText('Plan', 'a', 1),
        delay: const Duration(hours: 1),
        save: (title, body, revision) async {
          if (++call == 1) throw StateError('offline');
          throw const NoteConflict(NoteText('Plan', 'written on the web', 2));
        },
      );
      autosave.change(body: 'ab');
      await autosave.flush();
      autosave.change(body: 'abc');
      expect(await autosave.flush(), isFalse);
      expect(autosave.conflict?.body, 'written on the web');
      autosave.cancel();
    });
  });
}
