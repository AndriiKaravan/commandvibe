import 'dart:async';

import 'package:commandvibe/core/ui/adaptive_sheet.dart';

import 'package:commandvibe/core/platform/photo_drop.dart';
import 'package:commandvibe/core/platform/photo_source.dart';
import 'package:commandvibe/core/services_scope.dart';
import 'package:commandvibe/core/ui/glass_page.dart';
import 'package:commandvibe/features/photos/data/photos_repository.dart';
import 'package:commandvibe/features/photos/ui/submit_view_model.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Opens the camera/gallery chooser and runs the upload; completes when the sheet closes.
Future<void> showSubmitSheet(
  BuildContext context, {
  required String groupId,
  required int dayIndex,
  bool cameraOnly = false,
  String? caption,
}) {
  final services = ServicesScope.of(context);
  final viewModel = SubmitViewModel(
    services.photoSubmissions,
    services.photos,
    groupId: groupId,
    dayIndex: dayIndex,
    initialCaption: caption,
  );
  return showAdaptiveSheet<void>(
    context,
    builder: (_) => SubmitSheetBody(
      viewModel: viewModel,
      closeOnDone: true,
      cameraOnly: cameraOnly,
      isWeb: kIsWeb,
    ),
  ).whenComplete(viewModel.dispose);
}

/// What the sheet shows for each stage of an upload.
class SubmitSheetBody extends StatefulWidget {
  const SubmitSheetBody({
    super.key,
    required this.viewModel,
    this.closeOnDone = false,
    this.cameraOnly = false,
    this.isWeb = false,
    this.drops,
  });

  /// Files dragged onto the page; the web only, and not while the group asks for camera photos.
  final PhotoDrops? drops;

  final SubmitViewModel viewModel;
  final bool closeOnDone;

  /// The group takes camera photos only: the apps hide the gallery.
  final bool cameraOnly;

  /// A browser cannot be kept from the gallery, so the web only explains the rule.
  final bool isWeb;

  @override
  State<SubmitSheetBody> createState() => _SubmitSheetBodyState();
}

class _SubmitSheetBodyState extends State<SubmitSheetBody> {
  StreamSubscription<PhotoDropEvent>? _drops;
  late final TextEditingController _caption = TextEditingController(
    text: viewModel.caption,
  );
  bool _hovering = false;
  bool _popScheduled = false;

  SubmitViewModel get viewModel => widget.viewModel;
  bool get cameraOnly => widget.cameraOnly;
  bool get isWeb => widget.isWeb;

  bool get _dropEnabled => isWeb && !cameraOnly;

  @override
  void initState() {
    super.initState();
    if (_dropEnabled) {
      final drops =
          widget.drops ??
          PhotoDrops.platform(maxBytes: SubmitViewModel.maxUploadBytes);
      _drops = drops.events.listen(_onDrop);
    }
  }

  void _onDrop(PhotoDropEvent event) {
    switch (event) {
      case PhotoDropHover(:final active):
        setState(() => _hovering = active);
      case PhotoDropped(:final photo, :final count):
        setState(() => _hovering = false);
        unawaited(viewModel.drop(photo, count: count));
      case PhotoDropRefused(:final failure):
        setState(() => _hovering = false);
        viewModel.refuseDrop(tooLarge: failure == PhotoDropFailure.tooLarge);
    }
  }

  @override
  void dispose() {
    unawaited(_drops?.cancel());
    _caption.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final state = viewModel.state;
        if (state is SubmitDone && widget.closeOnDone && !_popScheduled) {
          _popScheduled = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) {
              Navigator.of(context).pop();
            }
          });
        }
        return AnimatedContainer(
          key: const Key('drop-zone'),
          duration: const Duration(milliseconds: 120),
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          padding: const EdgeInsets.fromLTRB(8, 4, 8, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: _hovering
                  ? Theme.of(context).colorScheme.primary
                  : Colors.transparent,
              width: 2,
            ),
            color: _hovering
                ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.08)
                : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: switch (state) {
              SubmitIdle() => _choices(l10n),
              // Until the sheet has closed, the sent state keeps the progress instead of flashing the buttons.
              SubmitDone() when !widget.closeOnDone => _choices(l10n),
              SubmitUploading() || SubmitDone() => [
                const Center(child: CircularProgressIndicator()),
                Center(child: Text(l10n.photoUploading)),
              ],
              SubmitConfirmReplace() => [
                Text(l10n.photoConfirmReplace),
                FilledButton(
                  key: const Key('confirm-replace'),
                  onPressed: viewModel.confirmReplace,
                  child: Text(l10n.photoReplaceYes),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  child: Text(l10n.photoCancel),
                ),
              ],
              SubmitFailed(:final error) => [
                FormMessage(_messageOf(l10n, error)),
                if (error == SubmitError.network || error == SubmitError.failed)
                  FilledButton(
                    onPressed: viewModel.retry,
                    child: Text(l10n.photoRetry),
                  ),
                ..._choices(l10n),
              ],
            },
          ),
        );
      },
    );
  }

  List<Widget> _choices(AppLocalizations l10n) => [
    TextField(
      key: const Key('caption-field'),
      controller: _caption,
      onChanged: (text) => viewModel.caption = text,
      onTapOutside: (_) => FocusScope.of(context).unfocus(),
      maxLength: maxCaptionLength,
      minLines: 1,
      maxLines: 3,
      keyboardType: TextInputType.text,
      textInputAction: TextInputAction.done,
      textCapitalization: TextCapitalization.sentences,
      decoration: InputDecoration(labelText: l10n.photoCaptionLabel),
    ),
    if (cameraOnly) ...[
      Text(isWeb ? l10n.photoCameraOnlyWeb : l10n.photoCameraOnly),
      if (isWeb) Text(l10n.photoDropOff),
    ],
    FilledButton.icon(
      key: const Key('pick-camera'),
      onPressed: () => viewModel.pick(PhotoOrigin.camera),
      icon: const Icon(Icons.photo_camera_outlined),
      label: Text(l10n.photoFromCamera),
    ),
    if (!cameraOnly || isWeb)
      OutlinedButton.icon(
        key: const Key('pick-gallery'),
        onPressed: () => viewModel.pick(PhotoOrigin.gallery),
        icon: const Icon(Icons.photo_library_outlined),
        label: Text(l10n.photoFromGallery),
      ),
    if (_dropEnabled)
      Text(
        _hovering ? l10n.photoDropRelease : l10n.photoDropHint,
        key: const Key('drop-hint'),
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodySmall,
      ),
  ];

  String _messageOf(AppLocalizations l10n, SubmitError error) =>
      switch (error) {
        SubmitError.tooLarge => l10n.photoErrTooLarge,
        SubmitError.heicUnsupported => l10n.photoErrHeic,
        SubmitError.unsupportedType ||
        SubmitError.invalidImage => l10n.photoErrInvalid,
        SubmitError.oneFileOnly => l10n.photoErrOneFile,
        SubmitError.dayClosed => l10n.photoErrDayClosed,
        SubmitError.revealPassed => l10n.photoErrRevealPassed,
        SubmitError.photoHidden => l10n.photoErrHidden,
        SubmitError.network || SubmitError.failed => l10n.photoErrNetwork,
      };
}
