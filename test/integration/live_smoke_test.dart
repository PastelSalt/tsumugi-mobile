// Checks that the app's real networking code reaches a deployed server, without creating or changing anything there.
// Skipped unless an address is given:
//
//   flutter test test/integration/live_smoke_test.dart --dart-define=TSUMUGI_SMOKE=https://tsumugi-webapp.vercel.app/api/v1
//
// It sends no password and registers no account. The full test (live_server_test.dart) creates accounts, so it only
// ever runs against a local server. A sleeping server needs up to two minutes, hence the long timeout.
@Timeout(Duration(minutes: 4))
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tsumugi_mobile/core/net/api_client.dart';
import 'package:tsumugi_mobile/core/net/auth_state.dart';
import 'package:tsumugi_mobile/core/net/session_cookie_store.dart';

const _api = String.fromEnvironment('TSUMUGI_SMOKE');

void main() {
  final skip = _api.isEmpty
      ? 'set --dart-define=TSUMUGI_SMOKE to check a deployed server'
      : null;

  test('the server answers over https', () async {
    expect(_api, startsWith('https://'));
    final health = await ApiClient(baseUrl: _api).get('/health');
    expect(health.map['status'], 'ok');
  }, skip: skip);

  test('a made-up session is looked up, refused, and forgotten; the app lands signed out', () async {
    final cookies = InMemoryCookieStore();
    await cookies.write('not-a-real-session');
    final client = ApiClient(baseUrl: _api, cookies: cookies);
    final container = ProviderContainer(
      overrides: [apiClientProvider.overrideWithValue(client)],
    );
    addTearDown(container.dispose);

    await expectLater(
      client.get('/workspace/snapshot'),
      throwsA(isA<ApiError>().having((e) => e.code, 'code', 'unauthenticated')),
    );
    await container.read(authProvider.notifier).bootstrap();
    expect(container.read(authProvider).status, AuthStatus.signedOut);
    expect(await cookies.read(), isNull);
  }, skip: skip);
}
