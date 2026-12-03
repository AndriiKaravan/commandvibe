import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:commandvibe/core/api/api_exception.dart';
import 'package:commandvibe/core/platform/session_lock.dart';
import 'package:commandvibe/core/platform/session_store.dart';
import 'package:http/http.dart' as http;

typedef _RawBody = ({
  Uint8List bytes,
  String contentType,
  Map<String, String> headers,
});

/// JSON client of the CommandVibe server.
///
/// Adds the access token and the realtime session id; on `401` refreshes the
/// session once — parallel requests share that refresh — and repeats the call.
class ApiClient {
  ApiClient({
    required this.baseUri,
    required SessionStore sessionStore,
    http.Client? client,
    String? Function()? realtimeSessionId,
    SessionLock? sessionLock,
    this.onSessionRejected,
  }) : _sessions = sessionStore,
       _lock = sessionLock ?? SessionLock.platform(),
       _client = client ?? http.Client(),
       _realtimeSessionId = realtimeSessionId ?? (() => null);

  static const realtimeHeader = 'x-realtime-session';

  /// Called when the server ended the session, as opposed to the person signing out.
  final void Function()? onSessionRejected;

  final Uri baseUri;
  final SessionStore _sessions;
  final SessionLock _lock;
  final http.Client _client;
  final String? Function() _realtimeSessionId;
  Future<StoredSession?>? _refreshing;

  /// Access token for the realtime socket; [forceRefresh] after the server refused the last one.
  Future<String?> accessToken({bool forceRefresh = false}) async {
    final session = await _sessions.read();
    if (session == null || !forceRefresh) {
      return session?.accessToken;
    }
    return (await _renewAfter(session))?.accessToken;
  }

  Future<Object?> get(String path) => _send('GET', path);

  Future<Object?> post(String path, {Object? body}) =>
      _send('POST', path, body: body);

  Future<Object?> put(String path, {Object? body}) =>
      _send('PUT', path, body: body);

  Future<Object?> patch(String path, {Object? body}) =>
      _send('PATCH', path, body: body);

  Future<Object?> delete(String path) => _send('DELETE', path);

  /// Sends raw [bytes] (a photo) with the same session handling; the answer is JSON like any other.
  Future<Object?> upload(
    String method,
    String path,
    Uint8List bytes, {
    required String contentType,
    Map<String, String> headers = const {},
  }) => _send(
    method,
    path,
    raw: (bytes: bytes, contentType: contentType, headers: headers),
  );

  /// A non-JSON answer such as an image; failures throw like any other call.
  Future<Uint8List> getBytes(String path) async {
    final response = await _exchange('GET', path);
    if (response.statusCode >= 300) {
      _decode(response);
    }
    return response.bodyBytes;
  }

  /// A text answer such as CSV, read as UTF-8.
  Future<String> getText(String path) async =>
      utf8.decode(await getBytes(path));

  Future<Object?> _send(
    String method,
    String path, {
    Object? body,
    _RawBody? raw,
  }) async => _decode(await _exchange(method, path, body: body, raw: raw));

  Future<http.Response> _exchange(
    String method,
    String path, {
    Object? body,
    _RawBody? raw,
  }) async {
    final session = await _sessions.read();
    var response = await _request(method, path, body, session, raw: raw);
    if (session != null && _isTokenFailure(response)) {
      final renewed = await _renewAfter(session);
      if (renewed == null) {
        throw ApiException(401, code: 'session_expired');
      }
      response = await _request(method, path, body, renewed, raw: raw);
    }
    return response;
  }

  // Only the server's `token_invalid` means "refresh"; other 401s (a wrong PIN) are answers.
  static bool _isTokenFailure(http.Response response) {
    if (response.statusCode != 401) {
      return false;
    }
    final body = _tryJson(response.body);
    return body is Map && body['code'] == 'token_invalid';
  }

  /// Fresh tokens after [used] was refused: someone else (another request or tab) may have
  /// rotated them already, and refreshing the old token again would count as reuse.
  Future<StoredSession?> _renewAfter(StoredSession used) async {
    final stored = await _sessions.read();
    if (stored == null) {
      return null;
    }
    if (stored.refreshToken != used.refreshToken) {
      return stored;
    }
    return _refreshShared(stored);
  }

  Future<http.Response> _request(
    String method,
    String path,
    Object? body,
    StoredSession? session, {
    _RawBody? raw,
  }) async {
    final request = http.Request(method, baseUri.resolve(path))
      ..headers['accept'] = 'application/json';
    if (session != null) {
      request.headers['authorization'] = 'Bearer ${session.accessToken}';
    }
    final realtime = _realtimeSessionId();
    if (realtime != null && realtime.isNotEmpty) {
      request.headers[realtimeHeader] = realtime;
    }
    if (raw != null) {
      request
        ..headers.addAll(raw.headers)
        ..headers['content-type'] = raw.contentType
        ..bodyBytes = raw.bytes;
    } else if (body != null) {
      request
        ..headers['content-type'] = 'application/json'
        ..body = jsonEncode(body);
    }
    try {
      return await http.Response.fromStream(await _client.send(request));
    } on http.ClientException catch (error) {
      throw NetworkException(error);
    }
  }

  Future<StoredSession?> _refreshShared(StoredSession stale) =>
      _refreshing ??= _lock.run(() => _refreshOnce(stale)).whenComplete(() {
        _refreshing = null;
      });

  /// While this one waited for the lock another tab may have rotated the tokens.
  Future<StoredSession?> _refreshOnce(StoredSession stale) async {
    final current = await _sessions.read();
    if (current == null) {
      return null;
    }
    return current.refreshToken != stale.refreshToken
        ? current
        : _refresh(current);
  }

  Future<StoredSession?> _refresh(StoredSession stale) async {
    final response = await _request('POST', '/auth/refresh', {
      'refreshToken': stale.refreshToken,
    }, null);
    if (response.statusCode >= 300) {
      // A rejected refresh token means the session is gone for good (revoked or reused), unless
      // someone else has stored newer tokens meanwhile.
      if (response.statusCode == 401 || response.statusCode == 400) {
        final latest = await _sessions.read();
        if (latest != null && latest.refreshToken != stale.refreshToken) {
          return latest;
        }
        await _sessions.clear();
        onSessionRejected?.call();
      }
      return null;
    }
    final json = jsonDecode(response.body) as Map<String, dynamic>;
    final renewed = stale.withTokens(
      accessToken: json['accessToken'] as String,
      refreshToken: json['refreshToken'] as String,
      expiresAt: json['expiresAt'] as int,
    );
    await _sessions.write(renewed);
    return renewed;
  }

  Object? _decode(http.Response response) {
    final decoded = response.body.isEmpty ? null : _tryJson(response.body);
    if (response.statusCode >= 300) {
      final map = decoded is Map<String, dynamic>
          ? decoded
          : const <String, dynamic>{};
      final code = map['code'] ?? map['message'];
      throw ApiException(
        response.statusCode,
        code: code is String ? code : null,
        details: map,
      );
    }
    return decoded;
  }

  static Object? _tryJson(String body) {
    try {
      return jsonDecode(body);
    } on FormatException {
      return null;
    }
  }
}
