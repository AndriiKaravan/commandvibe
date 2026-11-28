import 'package:commandvibe/core/api/api_exception.dart';
import 'package:commandvibe/features/groups/data/retention_repository.dart';
import 'package:flutter/foundation.dart';

/// The organizer's request to delete a group, and taking it back within the grace period.
class GroupDeletionViewModel extends ChangeNotifier {
  GroupDeletionViewModel(
    this._repository, {
    required this.groupId,
    required this.onChanged,
  });

  final RetentionRepository _repository;
  final String groupId;

  /// Called after the server accepted a change, so the screen reads the group again.
  final Future<void> Function() onChanged;

  bool _busy = false;
  bool _failed = false;

  bool get busy => _busy;
  bool get failed => _failed;

  Future<void> request() => _run(() => _repository.requestDeletion(groupId));

  Future<void> cancel() => _run(() => _repository.cancelDeletion(groupId));

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) {
      return;
    }
    _busy = true;
    _failed = false;
    notifyListeners();
    try {
      await action();
      await onChanged();
    } on ApiException {
      _failed = true;
    } on NetworkException {
      _failed = true;
    }
    _busy = false;
    notifyListeners();
  }
}
