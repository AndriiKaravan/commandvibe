import 'package:commandvibe/core/ui/adaptive_sheet.dart';
import 'package:commandvibe/core/ui/confirm_dialog.dart';
import 'package:commandvibe/features/photos/data/photos_models.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// Lets the person pick why they report; null when they closed the sheet.
Future<ComplaintReason?> askComplaintReason(
  BuildContext context,
  List<(ComplaintReason, String)> choices,
) => showAdaptiveSheet<ComplaintReason>(
  context,
  builder: (context) => SafeArea(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (value, label) in choices)
          ListTile(
            title: Text(label),
            onTap: () => Navigator.of(context).pop(value),
          ),
      ],
    ),
  ),
);

/// The reasons offered for a comment: "not the task" means nothing there.
List<(ComplaintReason, String)> commentReasons(AppLocalizations l10n) => [
  (ComplaintReason.inappropriate, l10n.commentReasonInappropriate),
  (ComplaintReason.other, l10n.photoReasonOther),
];

/// True when the person confirmed blocking [name].
Future<bool> confirmBlock(BuildContext context, String name) {
  final l10n = AppLocalizations.of(context);
  return confirmDestructive(
    context,
    title: l10n.blockTitle(name),
    body: l10n.blockBody,
    confirmLabel: l10n.blockConfirm,
  );
}
