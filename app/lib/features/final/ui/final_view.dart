import 'dart:typed_data';
import 'package:commandvibe/core/design/app_button.dart';

import 'package:commandvibe/core/platform/file_saver.dart';
import 'package:commandvibe/core/services_scope.dart';
import 'package:commandvibe/core/theme/glass_panel.dart';
import 'package:commandvibe/core/ui/window_size.dart';
import 'package:commandvibe/features/final/data/final_models.dart';
import 'package:commandvibe/features/final/ui/final_body.dart';
import 'package:commandvibe/features/final/ui/final_video_card.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:commandvibe/core/ui/status_message.dart';
import 'package:commandvibe/features/groups/data/groups_repository.dart';
import 'package:commandvibe/features/repeat/ui/repeat_game_card.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// The game's results for everyone: places, awards, prizes and the photo collage.
class FinalView extends StatefulWidget {
  const FinalView({super.key, required this.groupId});

  final String groupId;

  @override
  State<FinalView> createState() => _FinalViewState();
}

class _FinalViewState extends State<FinalView> {
  Future<FinalData>? _final;
  Future<Uint8List>? _collage;
  Future<GroupSummary>? _group;
  Future<bool>? _isOrganizer;
  FinalVideoViewModel? _video;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final repository = ServicesScope.of(context).finals;
    _final ??= repository.load(widget.groupId);
    _collage ??= repository.collage(widget.groupId);
    _group ??= ServicesScope.of(context).groups.group(widget.groupId);
    _isOrganizer ??= ServicesScope.of(
      context,
    ).sessions.read().then((session) => session?.isOrganizer ?? false);
    _video ??= FinalVideoViewModel(
      repository,
      groupId: widget.groupId,
      save: (bytes) => saveFile(bytes, 'commandvibe-final.mp4', 'video/mp4'),
    );
  }

  Future<void> _repeat(String name, DateTime startDate) async {
    final router = GoRouter.of(context);
    final created = await ServicesScope.of(
      context,
    ).repeat.repeat(widget.groupId, startDate: startDate, name: name);
    router.go('/g/${created.groupId}/invite');
  }

  void _retry() {
    final repository = ServicesScope.of(context).finals;
    setState(() {
      _final = repository.load(widget.groupId);
      _collage = repository.collage(widget.groupId);
    });
  }

  @override
  void dispose() {
    _video?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.finalTitle),
        backgroundColor: Colors.transparent,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: singleColumnMaxWidth),
            child: FutureBuilder<FinalData>(
              future: _final,
              builder: (context, snapshot) => switch (snapshot) {
                AsyncSnapshot(:final data?) => ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    FinalBody(
                      data: data,
                      collage: _CollageCard(future: _collage!),
                    ),
                    FutureBuilder<bool>(
                      future: _isOrganizer,
                      builder: (context, owner) => owner.data == true
                          ? Padding(
                              padding: const EdgeInsets.only(top: 16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                spacing: 16,
                                children: [
                                  FinalVideoCardBody(viewModel: _video!),
                                  FutureBuilder<GroupSummary>(
                                    future: _group,
                                    builder: (context, group) => switch (group
                                        .data) {
                                      GroupSummary(:final nextGameName?) =>
                                        // Started already: a second game would split the team.
                                        Text(
                                          AppLocalizations.of(
                                            context,
                                          ).nextGameTitle(nextGameName),
                                        ),
                                      final summary? => RepeatGameCard(
                                        groupName: summary.name,
                                        onStart: _repeat,
                                      ),
                                      null => const SizedBox.shrink(),
                                    },
                                  ),
                                ],
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
                AsyncSnapshot(hasError: true) => LoadFailedMessage(
                  onRetry: _retry,
                ),
                _ => const Center(child: CircularProgressIndicator()),
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _CollageCard extends StatelessWidget {
  const _CollageCard({required this.future});

  final Future<Uint8List> future;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return FutureBuilder<Uint8List>(
      future: future,
      builder: (context, snapshot) {
        final bytes = snapshot.data;
        if (bytes == null) {
          return snapshot.hasError
              ? const SizedBox.shrink()
              : const Center(child: CircularProgressIndicator());
        }
        return GlassPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              Text(
                l10n.finalCollage,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.memory(
                  bytes,
                  fit: BoxFit.contain,
                  semanticLabel: l10n.finalCollage,
                ),
              ),
              AppButton.secondary(
                key: const Key('share-collage'),
                label: l10n.finalShare,
                icon: Icons.ios_share,
                expand: true,
                onPressed: () =>
                    saveFile(bytes, 'commandvibe-collage.jpg', 'image/jpeg'),
              ),
            ],
          ),
        );
      },
    );
  }
}
