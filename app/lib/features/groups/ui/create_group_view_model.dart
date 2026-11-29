import 'dart:developer' as developer;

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
    Future<void> Function(String groupId)? enableSanta,
  }) : _timezone = timezone,
       _enableSanta = enableSanta;

  final GroupsRepository _repository;
  final Future<String> Function() _timezone;

  // Santa is a nicety on top of the group: its failure must not undo the creation.
  final Future<void> Function(String groupId)? _enableSanta;

  bool playsToo = true;
  bool approveNew = false;

  /// Whether the new group also gets a Secret Santa.
  bool santa = false;

  void setSanta(bool value) {
    santa = value;
    notifyListeners();
  }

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

  /// [language] is what the server writes to the group in; anything but `en` is Ukrainian.
  Future<void> create(String rawName, {String language = 'uk'}) async {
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
          language: language == 'en' ? 'en' : 'uk',
        ),
      );
      if (santa && _created != null) {
        await _startSanta(_created!.groupId);
      }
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

  Future<void> _startSanta(String groupId) async {
    try {
      await _enableSanta?.call(groupId);
    } on Exception catch (error) {
      developer.log('could not start Santa', name: 'groups', error: error);
    }
  }
}
