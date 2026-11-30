import 'package:commandvibe/core/platform/session_store.dart';
import 'package:commandvibe/core/router.dart';
import 'package:flutter_test/flutter_test.dart';

class _Store implements SessionStore {
  _Store(this.session);

  StoredSession? session;

  @override
  Future<StoredSession?> read() async => session;

  @override
  Future<void> write(StoredSession value) async => session = value;

  @override
  Future<void> clear() async => session = null;
}

StoredSession _session(String kind) => StoredSession(
  accessToken: 'a',
  refreshToken: 'r',
  expiresAt: 1,
  kind: kind,
  groupId: 'g1',
);

void main() {
  group('organizerGate', () {
    test('should let an organizer into the organizer pages', () async {
      expect(await organizerGate(_Store(_session('organizer')), 'g1'), isNull);
    });

    test(
      'should send a member of the group to the group, not the panel',
      () async {
        expect(await organizerGate(_Store(_session('member')), 'g1'), '/g/g1');
      },
    );

    test('should send somebody without a session to the start', () async {
      expect(await organizerGate(_Store(null), 'g1'), '/');
    });
  });
}
