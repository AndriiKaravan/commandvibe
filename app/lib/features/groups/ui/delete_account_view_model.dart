import 'dart:developer';

import 'package:commandvibe/core/api/api_exception.dart';
import 'package:commandvibe/features/groups/data/groups_repository.dart';
import 'package:commandvibe/features/groups/data/retention_repository.dart';
import 'package:flutter/foundation.dart';

/// "Delete account": shows which groups disappear, then erases everything.
class DeleteAccountViewModel extends ChangeNotifier {
  DeleteAccountViewModel(
    this._groups,
    this._retention, {
    required this.endSession,
    this.revokeAppleSignIn,
  });

  final GroupsRepository _groups;
  final RetentionRepository _retention;

  /// Signs this device out once the account is gone.
  final Future<void> Function() endSession;

  /// Revokes the Sign in with Apple grant, as Apple asks of a deleted account.
  ///
  /// Runs first: once the server erased the account there is no user left to
  /// confirm with Apple. A failure never keeps the account.
  final Future<void> Function()? revokeAppleSignIn;

  List<OwnedGroup> _owned = const [];
  bool _listed = false;
  bool _working = false;
  bool _failed = false;

  /// The groups that will disappear.
  List<OwnedGroup> get groups => _owned;

  /// Whether [groups] came from the server; without it the dialog must not claim there are none.
  bool get listed => _listed;
  bool get working => _working;
  bool get failed => _failed;

  Future<void> load() async {
    try {
      _owned = await _groups.owned();
      _listed = true;
    } on ApiException {
      _listed = false;
    } on NetworkException {
      _listed = false;
    }
    notifyListeners();
  }

  /// True once the account is gone and the device is signed out.
  Future<bool> delete() async {
    if (_working) {
      return false;
    }
    _working = true;
    _failed = false;
    notifyListeners();
    try {
      await revokeAppleSignIn?.call();
    } on Object catch (error) {
      log('Apple sign-in not revoked: ${error.runtimeType}', name: 'account');
    }
    try {
      await _retention.deleteAccount();
      try {
        await endSession();
      } on Object {
        // The account is gone; a local sign-out hiccup must not look like a failed deletion.
      }
      return true;
    } on ApiException {
      _failed = true;
    } on NetworkException {
      _failed = true;
    } finally {
      _working = false;
      notifyListeners();
    }
    return false;
  }
}
