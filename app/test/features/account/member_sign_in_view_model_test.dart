import 'package:commandvibe/core/api/api_exception.dart';
import 'package:commandvibe/core/platform/organizer_sign_in.dart';
import 'package:commandvibe/features/account/data/account_linker.dart';
import 'package:commandvibe/features/account/ui/member_sign_in_view_model.dart';
import 'package:commandvibe/features/join/data/join_repository.dart';
import 'package:commandvibe/features/organizer_auth/data/organizer_auth_repository.dart'
    show SignInMethod;
import 'package:flutter_test/flutter_test.dart';

class _SignIn implements OrganizerSignIn {
  Object? failure;
  String? redirected;

  @override
  Future<String?> google() async =>
      failure == null ? 'id-token' : throw failure!;

  @override
  Future<String?> apple() => google();

  @override
  Future<String?> completeRedirect() async => redirected;

  @override
  Future<void> signOut() async {}
}

class _Api implements MemberAccountApi {
  List<AccountGroup> found = const [];
  Object? failure;
  final entered = <String>[];

  @override
  Future<List<AccountGroup>> groups(String idToken) async =>
      failure == null ? found : throw failure!;

  @override
  Future<JoinedMember> enter(String idToken, String groupId) async {
    entered.add(groupId);
    return JoinedMember(
      id: 'm1',
      groupId: groupId,
      displayName: 'Ira',
      status: 'active',
    );
  }

  @override
  Future<AccountProvider?> linked(String groupId) async => null;

  @override
  Future<void> link(String groupId, String idToken) async {}

  @override
  Future<void> unlink(String groupId) async {}

  @override
  Future<JoinedMember> signIn(String token, String idToken) =>
      throw UnimplementedError();
}

class _Pending implements PendingAccountStore {
  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String? next) async => value = next;
}

const _office = AccountGroup(id: 'g1', name: 'Office', displayName: 'Ira');
const _family = AccountGroup(id: 'g2', name: 'Family', displayName: 'Mum');

void main() {
  group('MemberSignInViewModel', () {
    late _SignIn signIn;
    late _Api api;
    late _Pending pending;
    late MemberSignInViewModel model;

    setUp(() {
      signIn = _SignIn();
      api = _Api();
      pending = _Pending();
      model = MemberSignInViewModel(AccountLinker(signIn, api, pending));
    });

    test('should go straight into the only group', () async {
      api.found = const [_office];

      await model.signIn(SignInMethod.google);

      expect(api.entered, ['g1']);
      expect(model.member!.groupId, 'g1');
    });

    test('should offer a choice between several groups', () async {
      api.found = const [_office, _family];

      await model.signIn(SignInMethod.apple);

      expect(model.member, isNull);
      expect(model.groups, [_office, _family]);

      await model.choose(_family);

      expect(model.member!.groupId, 'g2');
    });

    test('should say that the account is linked nowhere', () async {
      await model.signIn(SignInMethod.google);

      expect(model.problem, MemberSignInProblem.noGroups);
    });

    test(
      'should stay quiet when the person closes the sign-in window',
      () async {
        signIn.failure = const SignInCancelled();

        await model.signIn(SignInMethod.google);

        expect(model.problem, isNull);
        expect(model.busy, isFalse);
      },
    );

    test('should report a failure', () async {
      api.failure = ApiException(500);

      await model.signIn(SignInMethod.google);

      expect(model.problem, MemberSignInProblem.failed);
    });

    test('should finish a sign-in that left the page for a redirect', () async {
      pending.value = 'find';
      signIn.redirected = 'id-token';
      api.found = const [_office];

      await model.completePending();

      expect(model.member!.groupId, 'g1');
    });
  });
}
