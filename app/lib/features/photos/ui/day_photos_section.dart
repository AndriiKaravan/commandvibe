import 'dart:math' as math;

import 'package:commandvibe/core/design/app_button.dart';
import 'package:commandvibe/core/design/tokens.dart';
import 'package:commandvibe/core/realtime/group_live.dart';
import 'package:commandvibe/core/services_scope.dart';
import 'package:commandvibe/core/theme/glass_panel.dart';
import 'package:commandvibe/core/ui/glass_page.dart';
import 'package:commandvibe/features/photos/data/photos_models.dart';
import 'package:commandvibe/features/photos/ui/blurred_photo_tile.dart';
import 'package:commandvibe/features/photos/ui/day_photos_view_model.dart';
import 'package:commandvibe/features/photos/ui/submit_sheet.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

/// The photos of today under the task card: the way to submit, and a strip of what the group has sent.
class DayPhotosCard extends StatefulWidget {
  const DayPhotosCard({
    super.key,
    required this.groupId,
    required this.dayIndex,
  });

  final String groupId;
  final int dayIndex;

  @override
  State<DayPhotosCard> createState() => _DayPhotosCardState();
}

class _DayPhotosCardState extends State<DayPhotosCard> {
  DayPhotosViewModel? _viewModel;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_viewModel == null) {
      final services = ServicesScope.of(context);
      _viewModel = DayPhotosViewModel(
        services.photoSubmissions,
        services.realtime,
        groupId: widget.groupId,
        dayIndex: widget.dayIndex,
      )..start();
    }
  }

  @override
  void dispose() {
    _viewModel?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = _viewModel!;
    final progress = context
        .getInheritedWidgetOfExactType<GroupLiveScope>()
        ?.live
        .progress;
    return ListenableBuilder(
      listenable: Listenable.merge([viewModel, ?progress]),
      builder: (context, _) {
        final day = viewModel.day;
        if (day == null) {
          return const SizedBox.shrink();
        }
        return DayPhotosSection(
          day: day,
          outOf: progress?.value?.dayOf(widget.dayIndex)?.total,
          loadFailed: viewModel.loadFailed,
          onImageFailed: viewModel.imageFailed,
          onOpen: (item) => context.push(
            '/g/${widget.groupId}/photo/${widget.dayIndex}/${item.memberId}',
          ),
          onSubmit: () async {
            await showSubmitSheet(
              context,
              groupId: widget.groupId,
              dayIndex: widget.dayIndex,
              cameraOnly: day.cameraOnly,
            );
            await viewModel.load();
          },
        );
      },
    );
  }
}

/// Pure presentation of one day's photos; the card above feeds it.
class DayPhotosSection extends StatelessWidget {
  const DayPhotosSection({
    super.key,
    required this.day,
    required this.loadFailed,
    required this.onSubmit,
    required this.onOpen,
    required this.onImageFailed,
    this.outOf,
  });

  final DaySubmissions day;

  /// How many people play, for "6 of 12"; null when the group size is not known yet.
  final int? outOf;
  final bool loadFailed;
  final VoidCallback onSubmit;
  final void Function(SubmissionItem item) onOpen;
  final VoidCallback onImageFailed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final mine = day.mine;
    final tiles = [?mine, ...day.items];
    final total = outOf;
    return GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(l10n.todayDoneTitle, style: text.titleMedium),
              ),
              Text(
                total == null
                    ? l10n.photoCount(day.total)
                    : l10n.todayDoneOf(day.total, total),
                style: text.labelMedium,
              ),
            ],
          ),
          _actions(context, l10n),
          if (day.canSubmit && day.revealed) Text(l10n.photoLateHint),
          if (tiles.any((tile) => tile.access == PhotoAccess.blur))
            _blurNote(context, l10n),
          if (tiles.isEmpty)
            Text(l10n.photoNoOthers)
          else
            LayoutBuilder(
              builder: (context, constraints) {
                // As many columns as fit tiles of about 160 px, at least two.
                final columns = math.max(
                  2,
                  ((constraints.maxWidth + AppSpacing.sm) /
                          (_tileWidth + AppSpacing.sm))
                      .floor(),
                );
                final width =
                    (constraints.maxWidth - AppSpacing.sm * (columns - 1)) /
                    columns;
                return Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    for (final tile in tiles) _tile(context, tile, width),
                  ],
                );
              },
            ),
          if (loadFailed) FormMessage(l10n.networkError),
        ],
      ),
    );
  }

  /// The width a photo tile aims for; the grid stretches the tiles a little to fill the row.
  static const _tileWidth = 160.0;

  /// The one line that says why some tiles are locked, instead of the same words on every tile.
  Widget _blurNote(BuildContext context, AppLocalizations l10n) {
    final locale = Localizations.localeOf(context).toString();
    final local = day.revealAt.toLocal();
    final date = DateFormat.MMMMd(locale).format(local);
    final time = DateFormat('H:mm', locale).format(local);
    final text = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.lock_outline, size: 20),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.photoBlurTitle, style: text.bodyMedium),
              Text(
                l10n.photoBlurReveal(date, time),
                style: text.bodySmall?.copyWith(
                  color: context.glass.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _actions(BuildContext context, AppLocalizations l10n) {
    final mine = day.mine;
    if (mine == null) {
      return day.canSubmit
          ? Align(
              alignment: AlignmentDirectional.centerStart,
              child: AppButton.primary(
                key: const Key('submit-photo'),
                label: l10n.photoSubmit,
                icon: Icons.photo_camera_outlined,
                onPressed: onSubmit,
              ),
            )
          : const SizedBox.shrink();
    }
    return Row(
      spacing: 8,
      children: [
        Chip(
          avatar: const Icon(Icons.check_circle_outline),
          label: Text(l10n.photoDone),
        ),
        if (!day.revealed && !mine.isHidden)
          TextButton(
            key: const Key('replace-photo'),
            onPressed: onSubmit,
            child: Text(l10n.photoReplace),
          ),
        if (mine.isHidden) Text(l10n.photoHiddenBadge),
      ],
    );
  }

  Widget _tile(BuildContext context, SubmissionItem item, double width) {
    final height = width * 0.75;
    if (item.access == PhotoAccess.blur) {
      return BlurredPhotoTile(
        blurUrl: item.blurUrl,
        revealAt: day.revealAt,
        onImageFailed: onImageFailed,
        width: width,
        height: height,
        lockOnly: true,
      );
    }
    final time = DateFormat.Hm(
      Localizations.localeOf(context).toString(),
    ).format(item.submittedAt.toLocal());
    return GestureDetector(
      key: Key('photo-${item.memberId}'),
      onTap: () => onOpen(item),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: SizedBox(
          width: width,
          height: height,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.network(
                item.photoUrl.toString(),
                fit: BoxFit.cover,
                cacheWidth: (width * MediaQuery.devicePixelRatioOf(context))
                    .round(),
                semanticLabel: item.displayName,
                errorBuilder: (context, error, stack) {
                  WidgetsBinding.instance.addPostFrameCallback(
                    (_) => onImageFailed(),
                  );
                  return const ColoredBox(color: Colors.black26);
                },
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  color: Colors.black54,
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                      Text(
                        time,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
