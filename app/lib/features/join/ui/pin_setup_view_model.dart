import 'package:commandvibe/core/forms/field_rules.dart';
import 'package:commandvibe/features/join/data/join_repository.dart';
import 'package:flutter/foundation.dart';

enum PinSetupStatus { idle, saving, saved, invalid, failed }

class PinSetupViewModel extends ChangeNotifier {
  PinSetupViewModel(this._repository);

  final JoinRepository _repository;
  PinSetupStatus _status = PinSetupStatus.idle;

  FieldProblem? _pinProblem;

  PinSetupStatus get status => _status;

  /// Why the typed PIN cannot be saved; shown under the field.
  FieldProblem? get pinProblem => _pinProblem;

  Future<void> save(String pin) async {
    _pinProblem = checkPin(pin);
    if (_pinProblem != null) {
      _set(PinSetupStatus.invalid);
      return;
    }
    _set(PinSetupStatus.saving);
    try {
      await _repository.setPin(pin);
      _set(PinSetupStatus.saved);
    } on Exception {
      _set(PinSetupStatus.failed);
    }
  }

  void _set(PinSetupStatus status) {
    _status = status;
    notifyListeners();
  }
}
