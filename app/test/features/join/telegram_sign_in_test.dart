import 'dart:convert';

import 'package:commandvibe/core/api/api_client.dart';
import 'package:commandvibe/core/platform/session_store.dart';
import 'package:commandvibe/core/platform/telegram_launch.dart';
import 'package:commandvibe/features/join/data/telegram_sign_in.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _Store implements SessionStore {
  StoredSession? session;

  @override
  Future<StoredSession?> read() async => session;

  @override
  Future<void> write(StoredSession value) async => session = value;

  @override
  Future<void> clear() async => session = null;
}

http.Response _json(Object body, int status) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

void main() {
  group('TelegramSignIn', () {
    final launch = TelegramLaunch(initData: 'hash=a', inviteToken: null);
    late _Store store;
    late List<http.Request> requests;

    TelegramSignIn signInWith(
      http.Response Function(http.Request) handler, [
      TelegramLaunch? l,
    ]) {
      store = _Store();
      requests = [];
      final api = ApiClient(
        baseUri: Uri.parse('https://api.test'),
        sessionStore: store,
        client: MockClient((request) async {
          requests.add(request);
          return handler(request);
        }),
        realtimeSessionId: () => null,
      );
      return TelegramSignIn(api, store, l ?? launch);
    }

    test(
      'should store the session when the Telegram user is already in the group',
      () async {
        final signIn = signInWith(
          (_) => _json({
            'accessToken': 'a',
            'refreshToken': 'r',
            'expiresAt': 9,
            'member': {
              'id': 'm1',
              'groupId': 'g1',
              'displayName': 'Olena',
              'status': 'active',
            },
          }, 201),
        );
        final member = await signIn.signIn('tok');
        expect(member?.id, 'm1');
        expect(store.session?.accessToken, 'a');
        expect(jsonDecode(requests.single.body), {
          'token': 'tok',
          'initData': 'hash=a',
        });
      },
    );

    test(
      'should return null and keep no session when the user is not linked yet',
      () async {
        final signIn = signInWith(
          (_) => _json({'message': 'telegram_unlinked'}, 404),
        );
        expect(await signIn.signIn('tok'), isNull);
        expect(store.session, isNull);
      },
    );

    test('should not call the server outside Telegram', () async {
      final signIn = TelegramSignIn(
        ApiClient(
          baseUri: Uri.parse('https://api.test'),
          sessionStore: _Store(),
          client: MockClient(
            (_) async => throw StateError('no request expected'),
          ),
          realtimeSessionId: () => null,
        ),
        _Store(),
        null,
      );
      expect(await signIn.signIn('tok'), isNull);
    });
  });
}
