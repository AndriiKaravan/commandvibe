import 'package:commandvibe/core/api/api_exception.dart';
import 'package:commandvibe/core/app_config.dart';
import 'package:commandvibe/core/forms/field_rules.dart';
import 'package:commandvibe/features/join/data/join_repository.dart';
import 'package:flutter/foundation.dart';

enum JoinStatus {
  loading,
  ready,
  submitting,
  joined,
  pending,
  organizerSignedIn,
  nameTaken,
  telegramTaken,
  invalidName,
  closed,

  /// Someone already joined with this personal link.
  personalUsed,
  full,
  networkError,
  error,
  consentRequired,
}

/// Matches the server's limit on display names.
const maxNameLength = 40;

/// The invite screen: group preview, then the name.
class JoinViewModel extends ChangeNotifier {
  JoinViewModel(
    this._repository, {
    required this.token,
    Future<bool> Function()? isOrganizerSignedIn,
    Future<JoinedMember?> Function(String token)? telegramSignIn,
    this.consentVersion = AppConfig.consentVersion,
  }) : _isOrganizerSignedIn = isOrganizerSignedIn ?? (() async => false),
       _telegramSignIn = telegramSignIn;

  final JoinRepository _repository;
  final String token;
  final String consentVersion;
  bool _consentGiven = false;

  // Joining would overwrite the organizer's session on this device.
  final Future<bool> Function() _isOrganizerSignedIn;

  // Set inside Telegram: a person the server already knows needs no form.
  final Future<JoinedMember?> Function(String token)? _telegramSignIn;

  JoinStatus _status = JoinStatus.loading;
  InvitePreview? _preview;
  JoinedMember? _member;
  FieldProblem? _nameProblem;

  JoinStatus get status => _status;

  /// Why the typed name cannot be sent; shown under the field.
  FieldProblem? get nameProblem => _nameProblem;
  String get groupName => _preview?.groupName ?? '';

  /// Known only when the signed-in organizer owns this group.
  String? get ownGroupId => _preview?.groupId;
  int get memberCount => _preview?.memberCount ?? 0;

  /// The name the organizer wrote for this personal link; the form does not ask for one.
  String? get personalName => _preview?.personalName;
  JoinedMember? get member => _member;
  bool get consentGiven => _consentGiven;

  void setConsent(bool value) {
    _consentGiven = value;
    if (value && _status == JoinStatus.consentRequired) {
      _status = JoinStatus.ready;
    }
    notifyListeners();
  }

  Future<void> load() async {
    _set(JoinStatus.loading);
    try {
      _preview = await _repository.preview(token);
      if (await _isOrganizerSignedIn()) {
        _set(JoinStatus.organizerSignedIn);
        return;
      }
      final known = await _knownTelegramMember();
      if (known == null) {
        _set(JoinStatus.ready);
        return;
      }
      _member = known;
      _set(known.status == 'pending' ? JoinStatus.pending : JoinStatus.joined);
    } on Exception catch (error) {
      _set(_statusFor(error));
    }
  }

  // A failed Telegram check must never block the plain name form.
  Future<JoinedMember?> _knownTelegramMember() async {
    try {
      return await _telegramSignIn?.call(token);
    } on Exception {
      return null;
    }
  }

  Future<void> submit(String rawName) async {
    if (_status == JoinStatus.organizerSignedIn) {
      return;
    }
    if (!_consentGiven) {
      _set(JoinStatus.consentRequired);
      return;
    }
    final fixed = personalName;
    if (fixed != null) {
      rawName = fixed;
    }
    _nameProblem = checkText(rawName, max: maxNameLength);
    if (_nameProblem != null) {
      _set(JoinStatus.invalidName);
      return;
    }
    final name = rawName.trim();
    _set(JoinStatus.submitting);
    try {
      _member = await _repository.join(
        token,
        name,
        consentVersion: consentVersion,
      );
      _set(
        _member!.status == 'pending' ? JoinStatus.pending : JoinStatus.joined,
      );
    } on Exception catch (error) {
      _set(_statusFor(error));
    }
  }

  JoinStatus _statusFor(Exception error) => switch (error) {
    ApiException(statusCode: 409, code: 'telegram_taken') =>
      JoinStatus.telegramTaken,
    ApiException(statusCode: 409) => JoinStatus.nameTaken,
    ApiException(statusCode: 410, code: 'personal_link_used') =>
      JoinStatus.personalUsed,
    ApiException(statusCode: 410) => JoinStatus.closed,
    ApiException(statusCode: 422, code: 'group_full') => JoinStatus.full,
    ApiException(statusCode: 422) => JoinStatus.invalidName,
    NetworkException() => JoinStatus.networkError,
    _ => JoinStatus.error,
  };

  void _set(JoinStatus status) {
    _status = status;
    notifyListeners();
  }
}
