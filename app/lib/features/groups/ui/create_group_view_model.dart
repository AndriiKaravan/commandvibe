import 'package:commandvibe/core/api/api_exception.dart';
import 'package:commandvibe/core/forms/field_rules.dart';
import 'package:commandvibe/features/groups/data/groups_repository.dart';
import 'package:flutter/foundation.dart';

/// Matches the server's limit on group names.
const maxGroupNameLength = 60;

enum CreateGroupError { invalidName, failed }

/// The organizer's new-group form (design 6: "I play too" on, approval off by default).
class CreateGroupViewModel extends ChangeNotifier {
  CreateGroupViewModel(
    this._repository, {
    required Future<String> Function() timezone,
  }) : _timezone = timezone;

  final GroupsRepository _repository;
  final Future<String> Function() _timezone;

  bool playsToo = true;
  bool approveNew = false;
  bool _busy = false;
  CreateGroupError? _error;
  CreatedGroup? _created;

  bool get isBusy => _busy;
  CreateGroupError? get error => _error;
  CreatedGroup? get created => _created;

  void setPlaysToo(bool value) {
    playsToo = value;
    notifyListeners();
  }

  void setApproveNew(bool value) {
    approveNew = value;
    notifyListeners();
  }

  /// Why the typed name cannot be sent; shown under the field.
  FieldProblem? get nameProblem => _nameProblem;
  FieldProblem? _nameProblem;

  Future<void> create(String rawName) async {
    final name = rawName.trim();
    _nameProblem = checkText(rawName, max: maxGroupNameLength);
    if (_nameProblem != null) {
      _error = CreateGroupError.invalidName;
      notifyListeners();
      return;
    }
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      _created = await _repository.create(
        CreateGroupRequest(
          name: name,
          timezone: await _timezone(),
          playsToo: playsToo,
          approveNew: approveNew,
        ),
      );
    } on ApiException catch (error) {
      _error = error.code == 'invalid_name'
          ? CreateGroupError.invalidName
          : CreateGroupError.failed;
    } on Exception {
      _error = CreateGroupError.failed;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }
}
