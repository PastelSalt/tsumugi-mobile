import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';

import '../data/workspace_store.dart';
import 'api_client.dart';
import 'live_store.dart';

/// Who is using the app.
/// - [unknown]: just launched, looking for a saved session.
/// - [connecting]: a session is saved and the server is being asked about it (it may be waking up).
/// - [unreachable]: a session is saved but the server could not be asked. The session is kept.
/// - [signedOut]: no account session. Welcome and the sign-in screens show.
/// - [signedIn]: a real account; data comes from the server.
/// - [demo]: the sample workspace. **Makes no network calls, stores nothing.** A permanent feature.
enum AuthStatus { unknown, connecting, unreachable, signedOut, signedIn, demo }

class AccountUser {
  const AccountUser({
    required this.id,
    required this.email,
    required this.displayName,
    required this.preferences,
  });

  final String id;
  final String email;
  final String displayName;

  /// Server-side preferences: theme, weekStart, motion, timeZone, ...
  final Map<String, dynamic> preferences;

  factory AccountUser.fromJson(Map<String, dynamic> j) => AccountUser(
    id: j['id'] as String,
    email: j['email'] as String,
    displayName: j['displayName'] as String,
    preferences: (j['preferences'] as Map?)?.cast<String, dynamic>() ?? {},
  );
}

class AuthState {
  const AuthState(this.status, {this.user, this.problem});
  final AuthStatus status;
  final AccountUser? user;

  /// Why the server could not be asked, in words for people ([AuthStatus.unreachable]).
  final String? problem;

  bool get isSignedIn => status == AuthStatus.signedIn;
  bool get isDemo => status == AuthStatus.demo;
}

/// The device's IANA time zone ("Asia/Taipei"), or null if it cannot be read. A provider so tests can fix it.
final deviceZoneProvider = Provider<Future<String?> Function()>(
  (ref) => () async {
    try {
      final zone = (await FlutterTimezone.getLocalTimezone().timeout(
        const Duration(seconds: 3),
      )).identifier;
      return zone.isEmpty ? null : zone;
    } catch (_) {
      return null; // unknown: the server keeps its default
    }
  },
);

/// How long signing out waits for the server before signing out on this device anyway.
const _signOutWait = Duration(seconds: 8);

class AuthNotifier extends Notifier<AuthState> {
  /// Rises with each new choice (sign in, sign out, demo), which cancels a launch check still waiting.
  int _attempt = 0;

  @override
  AuthState build() {
    final api = ref.read(apiClientProvider);
    // A 401 from any call means the session ended somewhere else (another device, password change).
    api.onUnauthenticated = _sessionEnded;
    api.onSlowChanged = (slow) {
      if (ref.mounted) ref.read(serverSlowProvider.notifier).set(slow);
    };
    return const AuthState(AuthStatus.unknown);
  }

  ApiClient get _api => ref.read(apiClientProvider);

  void _sessionEnded() {
    if (state.status != AuthStatus.signedIn) return;
    _leaveWorkspace();
    state = const AuthState(AuthStatus.signedOut);
  }

  void _leaveWorkspace() {
    ref.read(liveProvider.notifier).clear();
    ref.read(sessionProvider.notifier).reset();
  }

  /// At launch: if a session was saved, ask the server whether it is still good and load the workspace.
  Future<void> bootstrap() async {
    final saved = await _api.hasSession();
    if (state.status != AuthStatus.unknown) return; // the person already chose
    if (!saved) {
      state = const AuthState(AuthStatus.signedOut);
      return;
    }
    await reconnect();
  }

  /// Asks the server about the saved session. Only the server saying it has ended signs the person out; a server
  /// that cannot be reached or read leaves the session in place, to try again.
  Future<void> reconnect() async {
    final attempt = ++_attempt;
    state = const AuthState(AuthStatus.connecting);
    try {
      final user = _readUser(await _api.get('/auth/session'));
      if (attempt != _attempt) return;
      await _enter(user, attempt);
    } on ApiError catch (e) {
      if (attempt != _attempt) return;
      if (e.isUnauthenticated) {
        await _api.clearSession();
        if (attempt == _attempt) {
          state = const AuthState(AuthStatus.signedOut);
        }
      } else {
        state = AuthState(AuthStatus.unreachable, problem: e.message);
      }
    }
  }

  /// Starts a new choice: drops a launch check still waiting and anything it might load.
  int _supersede() {
    _leaveWorkspace();
    if (state.status == AuthStatus.connecting ||
        state.status == AuthStatus.unreachable) {
      state = const AuthState(AuthStatus.signedOut);
    }
    return ++_attempt;
  }

  AccountUser _readUser(ApiResponse response) {
    try {
      return AccountUser.fromJson(response.map);
    } catch (_) {
      throw unreadableAnswer;
    }
  }

  Future<void> login(String email, String password) async {
    final attempt = _supersede();
    final user = _readUser(
      await _api.post(
        '/auth/login',
        body: {'email': email, 'password': password},
      ),
    );
    if (attempt != _attempt) return;
    await _enter(user, attempt);
  }

  Future<void> register({
    required String email,
    required String password,
    required String displayName,
  }) async {
    final attempt = _supersede();
    final zone = await _deviceZone();
    final user = _readUser(
      await _api.post(
        '/auth/register',
        body: {
          'email': email,
          'password': password,
          'displayName': displayName,
          'acceptTerms': true,
          'timeZone': ?zone,
        },
      ),
    );
    if (attempt != _attempt) return;
    await _enter(user, attempt);
  }

  Future<void> _enter(AccountUser user, int attempt) async {
    // "Today" and "overdue" depend on the account's time zone; a brand-new account has the UTC placeholder.
    var account = user;
    final zone = await _deviceZone();
    if (zone != null &&
        user.preferences['timeZone'] == 'UTC' &&
        zone != 'UTC') {
      try {
        account = _readUser(
          await _api.patch(
            '/me',
            body: {
              'preferences': {'timeZone': zone},
            },
          ),
        );
      } on ApiError {
        // Keep going with the server's value.
      }
    }
    if (attempt != _attempt) return;
    await ref.read(liveProvider.notifier).load();
    if (attempt != _attempt) return;
    // Changes made to the sample data while waiting do not belong to the account.
    ref.read(sessionProvider.notifier).reset();
    state = AuthState(AuthStatus.signedIn, user: account);
  }

  Future<void> logout() async {
    _attempt++;
    try {
      await _api.post('/auth/logout').timeout(_signOutWait);
    } on ApiError {
      // Signing out locally is what matters.
    } on TimeoutException {
      // The server is slow; do not keep the person waiting.
    }
    await _api.clearSession();
    _leaveWorkspace();
    state = const AuthState(AuthStatus.signedOut);
  }

  /// The sample workspace: bundled data, no network, nothing stored. Never touches the API.
  void enterDemo() {
    _attempt++;
    _leaveWorkspace();
    state = const AuthState(AuthStatus.demo);
  }

  /// Back to Welcome from the demo.
  void leaveDemo() => state = const AuthState(AuthStatus.signedOut);

  Future<String?> _deviceZone() => ref.read(deviceZoneProvider)();
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);
