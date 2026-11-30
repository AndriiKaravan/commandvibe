import 'dart:typed_data';
import 'package:commandvibe/core/design/app_button.dart';

import 'package:commandvibe/core/api/api_exception.dart';
import 'package:commandvibe/core/theme/glass_panel.dart';
import 'package:commandvibe/core/ui/glass_page.dart';
import 'package:commandvibe/features/final/data/final_models.dart';
import 'package:commandvibe/features/final/data/final_repository.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

enum FinalVideoState { idle, rendering, ready, busy, failed }

/// The organizer's final video: render it on the server, then save the MP4.
class FinalVideoViewModel extends ChangeNotifier {
  FinalVideoViewModel(
    this._repository, {
    required this.groupId,
    required Future<void> Function(Uint8List bytes) save,
  }) : _save = save;

  final FinalRepository _repository;
  final String groupId;
  final Future<void> Function(Uint8List bytes) _save;

  FinalVideoState _state = FinalVideoState.idle;
  FinalVideo? _video;

  FinalVideoState get state => _state;
  FinalVideo? get video => _video;

  Future<void> render() async {
    _set(FinalVideoState.rendering);
    try {
      _video = await _repository.renderVideo(groupId);
      _set(FinalVideoState.ready);
    } on ApiException catch (failure) {
      _set(
        failure.statusCode == 429
            ? FinalVideoState.busy
            : FinalVideoState.failed,
      );
    } on NetworkException {
      _set(FinalVideoState.failed);
    }
  }

  Future<void> download() async {
    try {
      await _save(await _repository.video(groupId));
    } on ApiException {
      _set(FinalVideoState.failed);
    } on NetworkException {
      _set(FinalVideoState.failed);
    }
  }

  void _set(FinalVideoState state) {
    _state = state;
    notifyListeners();
  }
}

class FinalVideoCardBody extends StatelessWidget {
  const FinalVideoCardBody({super.key, required this.viewModel});

  final FinalVideoViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final state = viewModel.state;
        final video = viewModel.video;
        return GlassPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              Text(l10n.finalVideoTitle, style: text.titleLarge),
              Text(l10n.finalVideoHint),
              if (state == FinalVideoState.rendering) ...[
                const Center(child: CircularProgressIndicator()),
                Text(l10n.finalVideoRendering, textAlign: TextAlign.center),
              ] else ...[
                if (video != null && state == FinalVideoState.ready)
                  Text(l10n.finalVideoReady(video.seconds, video.photos)),
                if (state == FinalVideoState.busy)
                  FormMessage(l10n.finalVideoBusy),
                if (state == FinalVideoState.failed)
                  FormMessage(l10n.genericError),
                if (video != null && state == FinalVideoState.ready)
                  AppButton.primary(
                    key: const Key('download-video'),
                    label: l10n.finalVideoDownload,
                    icon: Icons.download,
                    expand: true,
                    onPressed: viewModel.download,
                  ),
                AppButton.secondary(
                  key: const Key('make-video'),
                  label: video == null
                      ? l10n.finalVideoMake
                      : l10n.finalVideoRemake,
                  icon: Icons.movie_creation_outlined,
                  expand: true,
                  onPressed: viewModel.render,
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
