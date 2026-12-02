import 'package:commandvibe/core/platform/organizer_sign_in.dart';
import 'package:commandvibe/features/account/data/account_linker.dart';
import 'package:commandvibe/features/join/data/join_repository.dart';
import 'package:commandvibe/features/organizer_auth/data/organizer_auth_repository.dart'
    show SignInMethod;
import 'package:flutter_test/flutter_test.dart';

class _SignIn implements OrganizerSignIn {
  String? token = 'id-token';
  String? redirected;
  int signOuts = 0;

  @override
  Future<String?> google() async => token;

  @override
  Future<String?> apple() async => token;

  @override
  Future<String?> completeRedirect() async => redirected;

  @override
  Future<void> signOut() async => signOuts++;
}

class _Api implements MemberAccountApi {
  @override
  Future<List<AccountGroup>> groups(String idToken) async => const [];

  @override
  Future<JoinedMember> enter(String idToken, String groupId) =>
      throw UnimplementedError();

  final links = <(String, String)>[];
  final signIns = <(String, String)>[];

  @override
  Future<AccountProvider?> linked(String groupId) async => null;

  @override
  Future<void> link(String groupId, String idToken) async =>
      links.add((groupId, idToken));

  @override
  Future<void> unlink(String groupId) async {}

  @override
  Future<JoinedMember> signIn(String token, String idToken) async {
    signIns.add((token, idToken));
    return const JoinedMember(
      id: 'm1',
      groupId: 'g1',
      displayName: 'Ira',
      status: 'active',
    );
  }
}

class _Pending implements PendingAccountStore {
  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String? next) async => value = next;
}

void main() {
  group('AccountLinker', () {
    late _SignIn signIn;
    late _Api api;
    late _Pending pending;
    late AccountLinker linker;

    setUp(() {
      signIn = _SignIn();
      api = _Api();
      pending = _Pending();
      linker = AccountLinker(signIn, api, pending);
    });

    test(
      'should link the account at once and leave Firebase signed out',
      () async {
        expect(await linker.link('g1', SignInMethod.google), isTrue);
        expect(api.links, [('g1', 'id-token')]);
        expect(signIn.signOuts, 1);
        expect(pending.value, isNull);
      },
    );

    test(
      'should finish a link that left for a redirect when the page comes back',
      () async {
        signIn.token = null;
        expect(await linker.link('g1', SignInMethod.apple), isFalse);
        expect(pending.value, 'link:g1');

        signIn.redirected = 'back-token';
        expect(await linker.completePendingLink('g1'), isTrue);
        expect(api.links, [('g1', 'back-token')]);
        expect(pending.value, isNull);
        expect(await linker.completePendingLink('g1'), isFalse);
      },
    );

    test(
      'should not finish a redirect meant for another group or a sign-in',
      () async {
        pending.value = 'link:g2';
        signIn.redirected = 'back-token';
        expect(await linker.completePendingLink('g1'), isFalse);
        expect(api.links, isEmpty);
        pending.value = 'login:t1';
        expect(await linker.completePendingLink('g1'), isFalse);
      },
    );

    test('should sign in with the account, also after a redirect', () async {
      final member = await linker.signIn('t1', SignInMethod.google);
      expect(member?.id, 'm1');
      expect(api.signIns, [('t1', 'id-token')]);
      expect(signIn.signOuts, 1);

      signIn.token = null;
      expect(await linker.signIn('t1', SignInMethod.google), isNull);
      expect(pending.value, 'login:t1');
      signIn.redirected = 'back-token';
      expect((await linker.completePendingSignIn('t1'))?.id, 'm1');
      expect(api.signIns.last, ('t1', 'back-token'));
      expect(pending.value, isNull);
    });
  });
}
