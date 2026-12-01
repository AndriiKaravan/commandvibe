import 'package:commandvibe/features/groups/data/groups_repository.dart';
import 'package:flutter/foundation.dart';

/// Shows the group's link as it is, and issues a fresh one on request; the old link stops working then, so it never
/// happens by itself.
class InviteViewModel extends ChangeNotifier {
  InviteViewModel(this._repository, {required this.groupId});

  final GroupsRepository _repository;
  final String groupId;

  bool _busy = false;
  bool _loading = true;
  bool _loadFailed = false;
  bool _failed = false;
  String? _inviteUrl;
  String? _groupName;
  bool _disposed = false;

  bool get isBusy => _busy;

  /// True until the current link is known (or known to be missing).
  bool get isLoading => _loading;

  /// The link could not be read; offering a new one then would needlessly kill the printed codes.
  bool get loadFailed => _loadFailed;
  bool get failed => _failed;
  String? get inviteUrl => _inviteUrl;

  /// Only decorates the printable code, so a failed read just leaves it out.
  String? get groupName => _groupName;

  /// Reads the link that is valid now; a missing link leaves the person with the choice to make a new one, a failure with a retry.
  Future<void> load() async {
    _loading = true;
    _loadFailed = false;
    notifyListeners();
    try {
      _inviteUrl = await _repository.currentInvite(groupId);
      if (_inviteUrl != null) {
        await _readGroupName();
      }
    } on Exception {
      _inviteUrl = null;
      _loadFailed = true;
    } on TypeError {
      _inviteUrl = null;
      _loadFailed = true;
    }
    _loading = false;
    if (!_disposed) {
      notifyListeners();
    }
  }

  Future<void> _readGroupName() async {
    try {
      _groupName = (await _repository.group(groupId)).name;
    } on Exception {
      _groupName = null;
    } on TypeError {
      _groupName = null;
    }
  }

  Future<void> rotate() async {
    if (_busy) {
      return;
    }
    _busy = true;
    _failed = false;
    notifyListeners();
    try {
      _inviteUrl = await _repository.rotateInvite(groupId);
      await _readGroupName();
    } on Exception {
      _failed = true;
    } on TypeError {
      _failed = true;
    }
    _busy = false;
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
