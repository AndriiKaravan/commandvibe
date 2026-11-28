import 'package:commandvibe/core/api/api_exception.dart';
import 'package:commandvibe/core/forms/field_rules.dart';
import 'package:commandvibe/features/join/data/join_repository.dart';
import 'package:flutter/foundation.dart';

enum ReturningStatus {
  idle,
  submitting,
  signedIn,
  wrongPin,
  locked,
  noSuchLogin,
  telegramTaken,

  /// A field is empty or malformed; [ReturningViewModel.nameProblem] and `pinProblem` say which.
  invalid,

  /// The server refused the name itself.
  invalidName,
  closed,
  networkError,
  error,
}

/// Matches the server's limit on display names.
const maxDisplayName = 40;

/// "I'm already playing": name + PIN on another device.
class ReturningViewModel extends ChangeNotifier {
  ReturningViewModel(this._repository, {required this.token});

  final JoinRepository _repository;
  final String token;

  ReturningStatus _status = ReturningStatus.idle;
  int _attemptsLeft = 0;
  int _lockedMinutes = 0;
  JoinedMember? _member;
  FieldProblem? _nameProblem;
  FieldProblem? _pinProblem;

  ReturningStatus get status => _status;
  FieldProblem? get nameProblem => _nameProblem;
  FieldProblem? get pinProblem => _pinProblem;
  int get attemptsLeft => _attemptsLeft;
  int get lockedMinutes => _lockedMinutes;
  JoinedMember? get member => _member;

  Future<void> submit(String name, String pin) async {
    _nameProblem = checkText(name, max: maxDisplayName);
    _pinProblem = checkPin(pin);
    if (_nameProblem != null || _pinProblem != null) {
      _set(ReturningStatus.invalid);
      return;
    }
    _set(ReturningStatus.submitting);
    try {
      _member = await _repository.returning(token, name.trim(), pin);
      _set(ReturningStatus.signedIn);
    } on ApiException catch (error) {
      switch (error) {
        case ApiException(statusCode: 429):
          _lockedMinutes =
              ((error.details['retryAfterSeconds'] as num? ?? 900) / 60).ceil();
          _set(ReturningStatus.locked);
        case ApiException(code: 'wrong_pin'):
          _attemptsLeft = error.details['attemptsLeft'] as int? ?? 0;
          _set(ReturningStatus.wrongPin);
        case ApiException(statusCode: 401):
          _set(ReturningStatus.noSuchLogin);
        case ApiException(code: 'telegram_taken'):
          _set(ReturningStatus.telegramTaken);
        case ApiException(code: 'invalid_name'):
          _set(ReturningStatus.invalidName);
        case ApiException(code: 'pin_must_be_4_digits'):
          _pinProblem = FieldProblem.pinFormat;
          _set(ReturningStatus.invalid);
        case ApiException(statusCode: 410):
          _set(ReturningStatus.closed);
        default:
          _set(ReturningStatus.error);
      }
    } on NetworkException {
      _set(ReturningStatus.networkError);
    }
  }

  void _set(ReturningStatus status) {
    _status = status;
    notifyListeners();
  }
}
