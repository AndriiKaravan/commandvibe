import 'package:commandvibe/core/platform/organizer_sign_in.dart';
import 'package:commandvibe/features/account/data/account_linker.dart';
import 'package:commandvibe/features/join/data/join_repository.dart';
import 'package:commandvibe/features/organizer_auth/data/organizer_auth_repository.dart'
    show SignInMethod;
import 'package:flutter/foundation.dart';

enum MemberSignInProblem { noGroups, failed }

/// "I'm already playing": the linked Google or Apple account finds the person's groups, no link needed.
class MemberSignInViewModel extends ChangeNotifier {
  MemberSignInViewModel(this._linker);

  final AccountLinker _linker;

  List<AccountGroup> _groups = const [];
  String? _idToken;
  JoinedMember? _member;
  MemberSignInProblem? _problem;
  bool _busy = false;

  /// Several groups to choose from; empty while there is nothing to choose.
  List<AccountGroup> get groups => _groups;
  JoinedMember? get member => _member;
  MemberSignInProblem? get problem => _problem;
  bool get busy => _busy;

  Future<void> completePending() =>
      _run(() async => _take(await _linker.completePendingFind()));

  Future<void> signIn(SignInMethod method) =>
      _run(() async => _take(await _linker.find(method)));

  Future<void> choose(AccountGroup group) => _run(() async {
    _member = await _linker.enter(_idToken!, group.id);
  });

  Future<void> _take(AccountMemberships? found) async {
    if (found == null) {
      return;
    }
    _idToken = found.idToken;
    _groups = const [];
    switch (found.groups) {
      case []:
        _problem = MemberSignInProblem.noGroups;
      case [final only]:
        _member = await _linker.enter(found.idToken, only.id);
      case final several:
        _groups = several;
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) {
      return;
    }
    _busy = true;
    _problem = null;
    notifyListeners();
    try {
      await action();
    } on SignInCancelled {
      // The person closed the window: nothing to tell them.
    } on Object {
      _problem = MemberSignInProblem.failed;
    }
    _busy = false;
    notifyListeners();
  }
}
