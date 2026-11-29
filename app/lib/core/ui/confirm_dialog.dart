import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// Asks before something is lost; true only when the person chose the red verb button.
///
/// With [typeToConfirm] the button stays off until that text is typed, for losses that
/// cannot be undone: a group, an account, all of one's data.
Future<bool> confirmDestructive(
  BuildContext context, {
  required String title,
  required String body,
  required String confirmLabel,
  String? typeToConfirm,
  Widget? details,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => _ConfirmDialog(
        title: title,
        body: body,
        confirmLabel: confirmLabel,
        typeToConfirm: typeToConfirm,
        details: details,
      ),
    ) ??
    false;

class _ConfirmDialog extends StatefulWidget {
  const _ConfirmDialog({
    required this.title,
    required this.body,
    required this.confirmLabel,
    required this.typeToConfirm,
    required this.details,
  });

  final String title;
  final String body;
  final String confirmLabel;
  final String? typeToConfirm;
  final Widget? details;

  @override
  State<_ConfirmDialog> createState() => _ConfirmDialogState();
}

class _ConfirmDialogState extends State<_ConfirmDialog> {
  final _typed = TextEditingController();

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  bool get _allowed {
    final expected = widget.typeToConfirm;
    return expected == null ||
        _typed.text.trim().toLowerCase() == expected.trim().toLowerCase();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final expected = widget.typeToConfirm;
    return AlertDialog(
      // Large system text must not push the buttons off the screen.
      scrollable: true,
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Text(widget.body),
          ?widget.details,
          if (expected != null) ...[
            Text(l10n.confirmTypeToDelete(expected)),
            TextField(
              key: const Key('confirm-typed'),
              controller: _typed,
              autocorrect: false,
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) {
                if (_allowed) {
                  Navigator.pop(context, true);
                }
              },
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          autofocus: true,
          onPressed: () => Navigator.pop(context, false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const Key('confirm-destructive'),
          style: FilledButton.styleFrom(
            backgroundColor: scheme.error,
            foregroundColor: scheme.onError,
          ),
          onPressed: _allowed ? () => Navigator.pop(context, true) : null,
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}
