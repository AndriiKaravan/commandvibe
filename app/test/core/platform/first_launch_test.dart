import 'package:commandvibe/core/platform/first_launch.dart';
import 'package:commandvibe/core/platform/organizer_sign_in.dart';
import 'package:commandvibe/core/platform/session_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Store implements SessionStore {
  StoredSession? session = const StoredSession(
    accessToken: 'a',
    refreshToken: 'r',
    expiresAt: 1,
    kind: 'organizer',
  );

  @override
  Future<StoredSession?> read() async => session;

  @override
  Future<void> write(StoredSession value) async => session = value;

  @override
  Future<void> clear() async => session = null;
}

class _SignIn implements OrganizerSignIn {
  int signOuts = 0;
  bool fails = false;

  @override
  Future<String?> google() async => null;

  @override
  Future<String?> apple() async => null;

  @override
  Future<String?> completeRedirect() async => null;

  @override
  Future<void> signOut() async {
    signOuts++;
    if (fails) {
      throw StateError('no firebase');
    }
  }
}

void main() {
  group('forgetLeftoverSession', () {
    late _Store store;
    late _SignIn signIn;

    setUp(() {
      store = _Store();
      signIn = _SignIn();
    });

    Future<SharedPreferences> prefs(Map<String, Object> values) async {
      SharedPreferences.setMockInitialValues(values);
      return SharedPreferences.getInstance();
    }

    test(
      'should drop what the Keychain kept from an earlier install',
      () async {
        final preferences = await prefs({});

        await forgetLeftoverSession(preferences, store, signIn);

        expect(store.session, isNull);
        expect(signIn.signOuts, 1);
      },
    );

    test('should do it once: the next launch keeps the new session', () async {
      final preferences = await prefs({});
      await forgetLeftoverSession(preferences, store, signIn);
      await store.write(
        const StoredSession(
          accessToken: 'b',
          refreshToken: 's',
          expiresAt: 2,
          kind: 'member',
        ),
      );

      await forgetLeftoverSession(preferences, store, signIn);

      expect(store.session, isNotNull);
      expect(signIn.signOuts, 1);
    });

    test(
      'should leave an update alone: its settings are still there',
      () async {
        final preferences = await prefs({'theme': 'dark'});

        await forgetLeftoverSession(preferences, store, signIn);

        expect(store.session, isNotNull);
        expect(signIn.signOuts, 0);
      },
    );

    test(
      'should forget the session even when Firebase cannot sign out',
      () async {
        signIn.fails = true;
        final preferences = await prefs({});

        await forgetLeftoverSession(preferences, store, signIn);

        expect(store.session, isNull);
      },
    );
  });
}
