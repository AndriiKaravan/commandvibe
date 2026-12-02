import 'dart:convert';

import 'package:commandvibe/core/api/api_client.dart';
import 'package:commandvibe/core/platform/session_store.dart';
import 'package:commandvibe/core/platform/session_store_web.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

StoredSession _session(String name) => StoredSession(
  accessToken: '$name-access',
  refreshToken: '$name-refresh',
  expiresAt: 100,
  kind: 'member',
  groupId: 'g1',
);

/// What another tab of the same browser does: it writes to the storage behind this tab's back.
Future<void> _anotherTabWrites(StoredSession session) =>
    SharedPreferencesStorePlatform.instance.setValue(
      'String',
      'flutter.cv_session',
      jsonEncode(session.toJson()),
    );

void main() {
  group('session shared between tabs', () {
    setUp(
      () => SharedPreferences.setMockInitialValues({
        'cv_session': jsonEncode(_session('first').toJson()),
      }),
    );

    test('should read what another tab has written since', () async {
      final store = PreferencesSessionStore();
      expect((await store.read())!.refreshToken, 'first-refresh');

      await _anotherTabWrites(_session('second'));

      expect((await store.read())!.refreshToken, 'second-refresh');
    });

    test(
      'should keep the session when another tab rotated the token first',
      () async {
        final store = PreferencesSessionStore();
        await store.read();
        final sent = <String>[];
        final client = ApiClient(
          baseUri: Uri.parse('https://api.test'),
          sessionStore: store,
          client: MockClient((request) async {
            if (request.url.path == '/auth/refresh') {
              sent.add(
                (jsonDecode(request.body) as Map)['refreshToken'] as String,
              );
              // The other tab got there first, between this tab's read and the server's answer.
              await _anotherTabWrites(_session('second'));
              return http.Response('{"message":"Unauthorized"}', 401);
            }
            return request.headers['authorization'] == 'Bearer second-access'
                ? http.Response('{"ok":true}', 200)
                : http.Response('{"code":"token_invalid"}', 401);
          }),
        );

        expect(await client.get('/me'), {'ok': true});
        expect((await store.read())!.refreshToken, 'second-refresh');
        expect(sent, ['first-refresh']);
      },
    );

    test(
      'should not send an old token when another tab has already refreshed',
      () async {
        final store = PreferencesSessionStore();
        await store.read();
        var refreshes = 0;
        final client = ApiClient(
          baseUri: Uri.parse('https://api.test'),
          sessionStore: store,
          client: MockClient((request) async {
            if (request.url.path == '/auth/refresh') {
              refreshes++;
              return http.Response('{"message":"Unauthorized"}', 401);
            }
            if (request.headers['authorization'] == 'Bearer first-access') {
              await _anotherTabWrites(_session('second'));
              return http.Response('{"code":"token_invalid"}', 401);
            }
            return http.Response('{"ok":true}', 200);
          }),
        );

        expect(await client.get('/me'), {'ok': true});
        expect(refreshes, 0);
      },
    );
  });
}
