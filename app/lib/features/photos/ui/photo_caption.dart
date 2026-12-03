import 'package:commandvibe/features/photos/data/photos_repository.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// The author's line under a photo, as in a photo app: the name in bold, then the caption.
class PhotoCaption extends StatelessWidget {
  const PhotoCaption({super.key, required this.author, required this.caption});

  final String author;
  final String caption;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium;
    return Text.rich(
      key: const Key('photo-caption'),
      TextSpan(
        style: style,
        children: [
          TextSpan(
            text: author,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          TextSpan(text: ' $caption'),
        ],
      ),
    );
  }
}

/// Asks for a new caption, starting from [initial]; null when the person cancels.
Future<String?> askCaption(BuildContext context, {String? initial}) =>
    showDialog<String>(
      context: context,
      builder: (context) => _CaptionDialog(initial: initial ?? ''),
    );

class _CaptionDialog extends StatefulWidget {
  const _CaptionDialog({required this.initial});

  final String initial;

  @override
  State<_CaptionDialog> createState() => _CaptionDialogState();
}

class _CaptionDialogState extends State<_CaptionDialog> {
  late final TextEditingController _text = TextEditingController(
    text: widget.initial,
  );

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _save() => Navigator.of(context).pop(_text.text.trim());

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(
        widget.initial.isEmpty ? l10n.photoCaptionAdd : l10n.photoCaptionEdit,
      ),
      content: TextField(
        key: const Key('caption-dialog-field'),
        controller: _text,
        autofocus: true,
        maxLength: maxCaptionLength,
        minLines: 1,
        maxLines: 3,
        keyboardType: TextInputType.text,
        textInputAction: TextInputAction.done,
        textCapitalization: TextCapitalization.sentences,
        onSubmitted: (_) => _save(),
        decoration: InputDecoration(labelText: l10n.photoCaptionLabel),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.photoCancel),
        ),
        FilledButton(
          key: const Key('caption-save'),
          onPressed: _save,
          child: Text(l10n.commentSave),
        ),
      ],
    );
  }
}

/// What to tell the author when a caption change is refused with [code].
String captionErrorText(AppLocalizations l10n, String? code) => switch (code) {
  'version_mismatch' => l10n.photoErrChanged,
  'reveal_passed' => l10n.photoErrRevealPassed,
  'photo_hidden' => l10n.photoErrHidden,
  'day_not_open' || 'game_finished' => l10n.photoErrDayClosed,
  _ => l10n.photoErrNetwork,
};
