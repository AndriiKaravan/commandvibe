import 'package:commandvibe/core/api/api_exception.dart';
import 'package:commandvibe/core/platform/organizer_sign_in.dart';
import 'package:commandvibe/features/account/data/account_linker.dart';
import 'package:commandvibe/features/join/data/join_repository.dart';
import 'package:commandvibe/features/organizer_auth/data/organizer_auth_repository.dart'
    show SignInMethod;
import 'package:flutter/foundation.dart';

enum AccountLinkMessage { taken, unlinked, failed }

AccountLinkMessage? _messageOf(Object error) => switch (error) {
  SignInCancelled() => null,
  ApiException(code: 'account_taken') => AccountLinkMessage.taken,
  ApiException(code: 'account_unlinked') => AccountLinkMessage.unlinked,
  _ => AccountLinkMessage.failed,
};

/// "Sign in from a new device": the member's linked Google or Apple account.
class AccountLinkViewModel extends ChangeNotifier {
  AccountLinkViewModel(this._linker, this._api, {required this.groupId});

  final AccountLinker _linker;
  final MemberAccountApi _api;
  final String groupId;

  AccountProvider? _provider;
  AccountLinkMessage? _message;
  bool _busy = false;

  AccountProvider? get provider => _provider;
  AccountLinkMessage? get message => _message;
  bool get busy => _busy;

  /// Reads the link and finishes one that came back from a web redirect.
  Future<void> load() => _run(() async {
    await _linker.completePendingLink(groupId);
    _provider = await _api.linked(groupId);
  });

  Future<void> link(SignInMethod method) => _run(() async {
    if (await _linker.link(groupId, method)) {
      _provider = await _api.linked(groupId);
    }
  });

  Future<void> unlink() => _run(() async {
    await _api.unlink(groupId);
    _provider = null;
  });

  Future<void> _run(Future<void> Function() action) async {
    _busy = true;
    _message = null;
    notifyListeners();
    try {
      await action();
    } on Object catch (error) {
      _message = _messageOf(error);
    }
    _busy = false;
    notifyListeners();
  }
}

/// The returning screen's other way in: the account linked earlier.
class AccountSignInViewModel extends ChangeNotifier {
  AccountSignInViewModel(this._linker, {required this.token});

  final AccountLinker _linker;
  final String token;

  JoinedMember? _member;
  AccountLinkMessage? _message;

  JoinedMember? get member => _member;
  AccountLinkMessage? get message => _message;

  Future<void> completePending() =>
      _run(() => _linker.completePendingSignIn(token));

  Future<void> signIn(SignInMethod method) =>
      _run(() => _linker.signIn(token, method));

  Future<void> _run(Future<JoinedMember?> Function() action) async {
    _message = null;
    try {
      _member = await action() ?? _member;
    } on Object catch (error) {
      _message = _messageOf(error);
    }
    notifyListeners();
  }
}
