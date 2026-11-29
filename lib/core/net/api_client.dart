import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'session_cookie_store.dart';

// The only place the app talks to the network (docs: webapp PLAN-D-01 section 10). The demo never reaches this
// code: it runs on bundled sample data. The server sends a session cookie; this client keeps just that one cookie
// value in secure storage and sends it back, so there is no cookie-jar package and nothing else is stored.

/// The live server, reached through the website's address: an installed app cannot change this, and the website can
/// be pointed at a moved server without a new build (website repo docs/PLAN-D-02.md).
const liveApiBase = 'https://tsumugi-webapp.vercel.app/api/v1';

/// A server on the development computer, as the Android emulator reaches it.
const localApiBase = 'http://10.0.2.2:3001/api/v1';

const _override = String.fromEnvironment('API_BASE');

/// Release builds use the live server and debug builds the local one. `--dart-define=API_BASE=…` overrides both.
const apiBase = _override != ''
    ? _override
    : (kDebugMode ? localApiBase : liveApiBase);

/// Answers a sleeping server's host gives before the server is up.
const _notUpYet = {502, 503, 504};

const _cannotReach =
    'Can’t reach Tsumugi right now. Check your connection and try again.';
const _notConfirmed =
    'Couldn’t confirm that change. Check whether it was saved before trying again.';

/// The server answered with something this build cannot read, most likely because the app is out of date.
const unreadableAnswer = ApiError(
  0,
  'unreadable',
  'This version of the app can’t read the server’s answer. Update Tsumugi.',
);

const _cookieName = 'tsumugi_sid';

/// One field problem from a `400 validation_failed` response.
class ApiFieldError {
  const ApiFieldError(this.path, this.message);
  final String path;
  final String message;
}

/// A failed request, in the shape the server's error envelope uses. `status` is 0 when the server could not be
/// reached at all.
class ApiError implements Exception {
  const ApiError(
    this.status,
    this.code,
    this.message, {
    this.fields = const [],
    this.details,
  });

  final int status;

  /// Stable code such as `auth.invalid_credentials`. Branch on this, never on [message].
  final String code;

  /// A sentence written for people.
  final String message;
  final List<ApiFieldError> fields;
  final Object? details;

  bool get isUnauthenticated => status == 401 && code == 'unauthenticated';
  bool get isOffline => status == 0;

  /// The message for one form field, if the server named it.
  String? fieldMessage(String path) {
    for (final f in fields) {
      if (f.path == path) return f.message;
    }
    return null;
  }

  @override
  String toString() => 'ApiError($status $code: $message)';
}

class ApiClient {
  ApiClient({
    Dio? dio,
    SessionCookieStore? cookies,
    String? baseUrl,
    this.slowAfter = const Duration(seconds: 5),
    this.retryDelay = const Duration(seconds: 1),
  }) : _cookies = cookies ?? InMemoryCookieStore(),
       _dio =
           dio ??
           Dio(
             BaseOptions(
               baseUrl: baseUrl ?? apiBase,
               connectTimeout: const Duration(seconds: 15),
               // A free server that is asleep takes about a minute to wake; the website's host waits up to two.
               receiveTimeout: const Duration(seconds: 100),
               sendTimeout: const Duration(seconds: 60),
               // Every status comes back as a response; errors are turned into ApiError below.
               validateStatus: (_) => true,
               headers: {'Accept': 'application/json'},
             ),
           ) {
    _dio.options.validateStatus = (_) => true;
    if (baseUrl != null) _dio.options.baseUrl = baseUrl;
  }

  final Dio _dio;
  final SessionCookieStore _cookies;
  String? _cookie;
  bool _loaded = false;

  /// Called when any request returns 401: the session ended somewhere else.
  void Function()? onUnauthenticated;

  /// Called with true when an answer has been awaited for [slowAfter], and false once nothing is slow any more.
  void Function(bool slow)? onSlowChanged;
  final Duration slowAfter;
  final Duration retryDelay;
  int _slow = 0;

  Future<void> _ensureCookie() async {
    if (_loaded) return;
    _cookie = await _cookies.read();
    _loaded = true;
  }

  /// Whether a session cookie is stored (the person was signed in last time).
  Future<bool> hasSession() async {
    await _ensureCookie();
    return _cookie != null;
  }

  Future<void> clearSession() async {
    _cookie = null;
    _loaded = true;
    await _cookies.clear();
  }

  Future<ApiResponse> get(String path, {Map<String, Object?>? query}) =>
      _send('GET', path, query: query);
  Future<ApiResponse> post(String path, {Object? body}) =>
      _send('POST', path, body: body);
  Future<ApiResponse> patch(String path, {Object? body}) =>
      _send('PATCH', path, body: body);
  Future<ApiResponse> delete(String path) => _send('DELETE', path);

  Future<ApiResponse> _send(
    String method,
    String path, {
    Map<String, Object?>? query,
    Object? body,
  }) async {
    await _ensureCookie();
    var counted = false;
    final timer = Timer(slowAfter, () {
      counted = true;
      if (++_slow == 1) onSlowChanged?.call(true);
    });
    final Response<dynamic> response;
    try {
      response = await _request(method, path, query: query, body: body);
    } finally {
      timer.cancel();
      if (counted && --_slow == 0) onSlowChanged?.call(false);
    }
    await _rememberCookie(response.headers.map['set-cookie']);
    final status = response.statusCode ?? 0;
    if (status == 204) return const ApiResponse(null, null);
    final json = response.data;
    if (_notUpYet.contains(status)) {
      throw ApiError(
        status,
        'network',
        method == 'GET' ? _cannotReach : _notConfirmed,
      );
    }
    if (status >= 200 && status < 300) {
      return json is Map<String, dynamic>
          ? ApiResponse(json['data'], json['meta'])
          : ApiResponse(json, null);
    }
    final error = _errorFrom(status, json);
    if (error.isUnauthenticated) onUnauthenticated?.call();
    throw error;
  }

  /// Sends one request. Only reads are tried a second time: repeating a change could make it happen twice.
  Future<Response<dynamic>> _request(
    String method,
    String path, {
    Map<String, Object?>? query,
    Object? body,
  }) async {
    for (var attempt = 1; ; attempt++) {
      final again = method == 'GET' && attempt == 1;
      try {
        final response = await _dio.request<dynamic>(
          path,
          data: body,
          queryParameters: query,
          options: Options(
            method: method,
            headers: {if (_cookie != null) 'cookie': '$_cookieName=$_cookie'},
            contentType: Headers.jsonContentType,
          ),
        );
        if (!again || !_notUpYet.contains(response.statusCode)) return response;
      } on DioException catch (e) {
        // A wait that already ran out is not repeated: it would double a long wait.
        final quick =
            e.type == DioExceptionType.connectionError ||
            e.type == DioExceptionType.connectionTimeout;
        if (!again || !quick) {
          throw ApiError(
            0,
            'network',
            method == 'GET' ? _cannotReach : _notConfirmed,
            details: e.type.name,
          );
        }
      }
      if (retryDelay > Duration.zero) await Future<void>.delayed(retryDelay);
    }
  }

  /// Picks the session cookie out of `Set-Cookie` headers and stores it; an empty or expired one signs out.
  Future<void> _rememberCookie(List<String>? headers) async {
    if (headers == null) return;
    for (final h in headers) {
      if (!h.startsWith('$_cookieName=')) continue;
      final value = h.substring(_cookieName.length + 1).split(';').first;
      final expired =
          value.isEmpty ||
          RegExp(r'expires=[^;]*1970', caseSensitive: false).hasMatch(h);
      if (expired) {
        await clearSession();
      } else {
        _cookie = value;
        _loaded = true;
        await _cookies.write(value);
      }
    }
  }

  ApiError _errorFrom(int status, Object? json) {
    final error = json is Map<String, dynamic> ? json['error'] : null;
    if (error is Map<String, dynamic>) {
      final details = error['details'];
      return ApiError(
        status,
        (error['code'] as String?) ?? 'unknown',
        (error['message'] as String?) ?? 'Something went wrong.',
        details: details,
        fields: [
          if (details is List)
            for (final d in details)
              if (d is Map<String, dynamic>)
                ApiFieldError(
                  (d['path'] as String?) ?? '',
                  (d['message'] as String?) ?? '',
                ),
        ],
      );
    }
    return ApiError(status, 'unknown', 'Something went wrong.');
  }
}

/// A successful response: the envelope's `data`, plus `meta` for paginated lists. `data` is null for `204`.
class ApiResponse {
  const ApiResponse(this.data, this.meta);
  final Object? data;
  final Object? meta;

  /// `data` as a JSON object.
  Map<String, dynamic> get map => data! as Map<String, dynamic>;

  /// `data` as a list of JSON objects.
  List<Map<String, dynamic>> get list => [
    for (final e in (data! as List)) e as Map<String, dynamic>,
  ];
}

/// Whether the app has been waiting a while for the server, which usually means it is waking up.
class ServerSlowNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool slow) => state = slow;
}

final serverSlowProvider = NotifierProvider<ServerSlowNotifier, bool>(
  ServerSlowNotifier.new,
);

/// The one client, shared by the whole app. Tests override it with a fake adapter.
final apiClientProvider = Provider<ApiClient>(
  (ref) => ApiClient(cookies: SecureCookieStore()),
);
