import 'package:commandvibe/core/api/api_client.dart';
import 'package:commandvibe/core/platform/organizer_sign_in.dart';
import 'package:commandvibe/core/platform/session_store.dart';
import 'package:commandvibe/features/join/data/join_repository.dart';
import 'package:commandvibe/features/organizer_auth/data/organizer_auth_repository.dart'
    show SignInMethod;
import 'package:shared_preferences/shared_preferences.dart';

/// The account a member linked to sign in without the PIN.
enum AccountProvider { google, apple }

/// One group a linked account plays in.
class AccountGroup {
  const AccountGroup({
    required this.id,
    required this.name,
    required this.displayName,
  });

  factory AccountGroup.fromJson(Map<String, dynamic> json) => AccountGroup(
    id: json['groupId'] as String,
    name: json['groupName'] as String,
    displayName: json['displayName'] as String,
  );

  final String id;
  final String name;

  /// The person's name in that group.
  final String displayName;
}

/// What an account turned out to play in; [idToken] is needed to enter one of them.
typedef AccountMemberships = ({String idToken, List<AccountGroup> groups});

/// The server side of a member's linked account.
abstract interface class MemberAccountApi {
  Future<AccountProvider?> linked(String groupId);
  Future<void> link(String groupId, String idToken);
  Future<void> unlink(String groupId);

  /// Signs in to the group behind [token] and keeps the session on the device.
  Future<JoinedMember> signIn(String token, String idToken);

  /// The groups the account plays in, asked without any invite link.
  Future<List<AccountGroup>> groups(String idToken);

  /// Signs in to one of those groups and keeps the session on the device.
  Future<JoinedMember> enter(String idToken, String groupId);
}

/// What a web redirect sign-in was started for, so the page can finish it when it comes back.
abstract interface class PendingAccountStore {
  Future<String?> read();
  Future<void> write(String? value);
}

/// Google or Apple for a member: link it, or sign in with it. Firebase is left signed out every
/// time, because a member's access is the server session; a Firebase user left behind could
/// later be taken for an organizer sign-in.
class AccountLinker {
  AccountLinker(this._signIn, this._api, this._pending);

  final OrganizerSignIn _signIn;
  final MemberAccountApi _api;
  final PendingAccountStore _pending;

  /// True when linked now; false when the page is leaving for a redirect.
  Future<bool> link(String groupId, SignInMethod method) async {
    final idToken = await _token(method, 'link:$groupId');
    if (idToken == null) {
      return false;
    }
    await _api.link(groupId, idToken);
    return true;
  }

  /// Finishes a link of this group that left for a redirect; true when it linked.
  Future<bool> completePendingLink(String groupId) async {
    final idToken = await _comeBack('link:$groupId');
    if (idToken == null) {
      return false;
    }
    await _api.link(groupId, idToken);
    return true;
  }

  /// The member, or null when the page is leaving for a redirect.
  Future<JoinedMember?> signIn(String token, SignInMethod method) async {
    final idToken = await _token(method, 'login:$token');
    return idToken == null ? null : _api.signIn(token, idToken);
  }

  Future<JoinedMember?> completePendingSignIn(String token) async {
    final idToken = await _comeBack('login:$token');
    return idToken == null ? null : _api.signIn(token, idToken);
  }

  static const _find = 'find';

  /// The account's groups, or null when the page is leaving for a redirect.
  Future<AccountMemberships?> find(SignInMethod method) async =>
      _memberships(await _token(method, _find));

  Future<AccountMemberships?> completePendingFind() async =>
      _memberships(await _comeBack(_find));

  Future<JoinedMember> enter(String idToken, String groupId) =>
      _api.enter(idToken, groupId);

  Future<AccountMemberships?> _memberships(String? idToken) async =>
      idToken == null
      ? null
      : (idToken: idToken, groups: await _api.groups(idToken));

  Future<String?> _token(SignInMethod method, String purpose) async {
    await _pending.write(purpose);
    try {
      final idToken = switch (method) {
        SignInMethod.google => await _signIn.google(),
        SignInMethod.apple => await _signIn.apple(),
      };
      if (idToken != null) {
        await _pending.write(null);
        await _signIn.signOut();
      }
      return idToken;
    } on Object {
      await _pending.write(null);
      rethrow;
    }
  }

  Future<String?> _comeBack(String purpose) async {
    if (await _pending.read() != purpose) {
      return null;
    }
    await _pending.write(null);
    final idToken = await _signIn.completeRedirect();
    if (idToken != null) {
      await _signIn.signOut();
    }
    return idToken;
  }
}

class ApiMemberAccount implements MemberAccountApi {
  ApiMemberAccount(this._api, this._sessions);

  final ApiClient _api;
  final SessionStore _sessions;

  @override
  Future<AccountProvider?> linked(String groupId) async {
    final json =
        await _api.get('/groups/$groupId/me/account') as Map<String, dynamic>;
    return AccountProvider.values.asNameMap()[json['provider']];
  }

  @override
  Future<void> link(String groupId, String idToken) =>
      _api.post('/groups/$groupId/me/account', body: {'idToken': idToken});

  @override
  Future<void> unlink(String groupId) =>
      _api.delete('/groups/$groupId/me/account');

  @override
  Future<JoinedMember> signIn(String token, String idToken) async =>
      storeSignedInSession(
        _sessions,
        await _api.post(
              '/join/account',
              body: {'token': token, 'idToken': idToken},
            )
            as Map<String, dynamic>,
      );
  @override
  Future<List<AccountGroup>> groups(String idToken) async {
    final json =
        await _api.post('/join/account/groups', body: {'idToken': idToken})
            as Map<String, dynamic>;
    return [
      for (final group in json['groups'] as List<dynamic>)
        AccountGroup.fromJson(group as Map<String, dynamic>),
    ];
  }

  @override
  Future<JoinedMember> enter(String idToken, String groupId) async =>
      storeSignedInSession(
        _sessions,
        await _api.post(
              '/join/account/enter',
              body: {'idToken': idToken, 'groupId': groupId},
            )
            as Map<String, dynamic>,
      );
}

class PrefsPendingAccountStore implements PendingAccountStore {
  static const _key = 'pending_account_sign_in';

  @override
  Future<String?> read() async =>
      (await SharedPreferences.getInstance()).getString(_key);

  @override
  Future<void> write(String? value) async {
    final prefs = await SharedPreferences.getInstance();
    if (value == null) {
      await prefs.remove(_key);
    } else {
      await prefs.setString(_key, value);
    }
  }
}
