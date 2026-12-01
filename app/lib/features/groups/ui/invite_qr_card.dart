import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:commandvibe/core/design/app_button.dart';
import 'package:commandvibe/core/design/app_card.dart';
import 'package:commandvibe/core/design/tokens.dart';
import 'package:commandvibe/core/platform/file_saver.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

typedef FileSaver = Future<void> Function(Uint8List, String, String);

/// The invite link as a QR code, to print, to put on a slide or to show on the whole screen at a meeting.
class InviteQrCard extends StatelessWidget {
  const InviteQrCard({
    super.key,
    required this.inviteUrl,
    this.groupName,
    this.onSave = saveFile,
  });

  final String inviteUrl;
  final String? groupName;
  final FileSaver onSave;

  Future<void> _download(BuildContext context, String caption) async {
    final failed = AppLocalizations.of(context).genericError;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _save(caption);
    } on Exception {
      messenger.showSnackBar(SnackBar(content: Text(failed)));
    }
  }

  Future<void> _save(String caption) async {
    final bytes = await renderInviteQrPng(
      inviteUrl: inviteUrl,
      groupName: groupName,
      caption: caption,
    );
    await onSave(bytes, 'commandvibe-invite.png', 'image/png');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AppCard(
      title: l10n.inviteQrTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(child: InviteQrBox(data: inviteUrl, size: 200)),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              AppButton.primary(
                key: const Key('qr-download'),
                label: l10n.inviteQrDownload,
                icon: Icons.download,
                onPressed: () => _download(context, l10n.inviteQrCaption),
              ),
              AppButton.secondary(
                key: const Key('qr-fullscreen'),
                label: l10n.inviteQrFullscreen,
                icon: Icons.fullscreen,
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) =>
                      _FullScreenQr(inviteUrl: inviteUrl, groupName: groupName),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Public so tests can read what the code carries.
/// A scanner needs dark modules on a light field whatever the theme is.
class InviteQrBox extends StatelessWidget {
  const InviteQrBox({super.key, required this.data, required this.size});

  final String data;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: AppLocalizations.of(context).inviteQrTitle,
    image: true,
    child: Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: QrImageView(
        data: data,
        size: size,
        backgroundColor: Colors.white,
        eyeStyle: const QrEyeStyle(
          eyeShape: QrEyeShape.square,
          color: Colors.black,
        ),
        dataModuleStyle: const QrDataModuleStyle(
          dataModuleShape: QrDataModuleShape.square,
          color: Colors.black,
        ),
      ),
    ),
  );
}

class _FullScreenQr extends StatelessWidget {
  const _FullScreenQr({required this.inviteUrl, required this.groupName});

  final String inviteUrl;
  final String? groupName;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final side = MediaQuery.sizeOf(context).shortestSide * 0.7;
    return Dialog.fullscreen(
      child: SafeArea(
        child: Stack(
          children: [
            Center(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (groupName case final name?)
                      Text(
                        name,
                        style: text.headlineMedium,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    const SizedBox(height: AppSpacing.md),
                    InviteQrBox(data: inviteUrl, size: side),
                    const SizedBox(height: AppSpacing.md),
                    Text(l10n.inviteQrCaption, style: text.titleLarge),
                  ],
                ),
              ),
            ),
            Positioned(
              top: AppSpacing.sm,
              right: AppSpacing.sm,
              child: IconButton(
                key: const Key('qr-close'),
                tooltip: l10n.inviteQrClose,
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A printable sheet: the group's name, the code and a short line under it, black on white.
Future<Uint8List> renderInviteQrPng({
  required String inviteUrl,
  required String caption,
  String? groupName,
}) async {
  const width = 1024.0;
  const code = 768.0;
  const margin = (width - code) / 2;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);

  TextPainter line(String value, double fontSize, FontWeight weight) =>
      TextPainter(
        text: TextSpan(
          text: value,
          style: TextStyle(
            color: Colors.black,
            fontSize: fontSize,
            fontWeight: weight,
          ),
        ),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
        maxLines: 2,
        ellipsis: '…',
      )..layout(maxWidth: width - 2 * margin);

  final title = groupName == null ? null : line(groupName, 56, FontWeight.w700);
  final note = line(caption, 44, FontWeight.w400);
  final top = title == null ? margin : margin + title.height + 96;
  final height = top + code + 96 + note.height + margin;

  canvas.drawRect(
    Rect.fromLTWH(0, 0, width, height),
    Paint()..color = Colors.white,
  );
  title?.paint(canvas, Offset((width - title.width) / 2, margin));
  canvas.save();
  canvas.translate(margin, top);
  QrPainter(
    data: inviteUrl,
    version: QrVersions.auto,
    eyeStyle: const QrEyeStyle(
      eyeShape: QrEyeShape.square,
      color: Colors.black,
    ),
    dataModuleStyle: const QrDataModuleStyle(
      dataModuleShape: QrDataModuleShape.square,
      color: Colors.black,
    ),
  ).paint(canvas, const Size(code, code));
  canvas.restore();
  note.paint(canvas, Offset((width - note.width) / 2, top + code + 96));

  final image = await recorder.endRecording().toImage(
    width.toInt(),
    height.ceil(),
  );
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
}
