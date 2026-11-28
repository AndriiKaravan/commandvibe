import 'package:commandvibe/core/platform/invite_link_source.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';

/// Why a form field cannot be sent; the same rules the server applies.
enum FieldProblem { empty, tooLong, pinFormat, inviteFormat }

final _pin = RegExp(r'^\d{4}$');

/// Text is measured trimmed, so a field of spaces counts as empty.
FieldProblem? checkText(String raw, {required int max}) {
  final text = raw.trim();
  if (text.isEmpty) {
    return FieldProblem.empty;
  }
  return text.length > max ? FieldProblem.tooLong : null;
}

FieldProblem? checkPin(String raw) {
  if (raw.trim().isEmpty) {
    return FieldProblem.empty;
  }
  return _pin.hasMatch(raw) ? null : FieldProblem.pinFormat;
}

FieldProblem? checkInvite(String raw) {
  if (raw.trim().isEmpty) {
    return FieldProblem.empty;
  }
  return inviteTokenFromInput(raw) == null ? FieldProblem.inviteFormat : null;
}

/// The message under the field; [max] is the limit for [FieldProblem.tooLong].
String fieldProblemText(
  AppLocalizations l10n,
  FieldProblem problem, {
  int max = 0,
}) => switch (problem) {
  FieldProblem.empty => l10n.fieldRequired,
  FieldProblem.tooLong => l10n.fieldTooLong(max),
  FieldProblem.pinFormat => l10n.pinInvalid,
  FieldProblem.inviteFormat => l10n.fieldInviteFormat,
};
