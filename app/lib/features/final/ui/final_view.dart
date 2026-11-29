import 'dart:typed_data';

import 'package:commandvibe/core/platform/file_saver.dart';
import 'package:commandvibe/core/services_scope.dart';
import 'package:commandvibe/core/theme/glass_panel.dart';
import 'package:commandvibe/core/ui/window_size.dart';
import 'package:commandvibe/features/final/data/final_models.dart';
import 'package:commandvibe/features/final/ui/final_body.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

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

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final repository = ServicesScope.of(context).finals;
    _final ??= repository.load(widget.groupId);
    _collage ??= repository.collage(widget.groupId);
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
                  ],
                ),
                AsyncSnapshot(hasError: true) => Center(
                  child: Text(l10n.networkError),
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
              OutlinedButton.icon(
                key: const Key('share-collage'),
                onPressed: () =>
                    saveFile(bytes, 'commandvibe-collage.jpg', 'image/jpeg'),
                icon: const Icon(Icons.ios_share),
                label: Text(l10n.finalShare),
              ),
            ],
          ),
        );
      },
    );
  }
}
