import 'package:commandvibe/core/design/app_button.dart';
import 'package:commandvibe/core/design/tokens.dart';
import 'package:commandvibe/core/realtime/group_live.dart';
import 'package:commandvibe/core/services_scope.dart';
import 'package:commandvibe/core/theme/glass_panel.dart';
import 'package:commandvibe/core/ui/glass_page.dart';
import 'package:commandvibe/features/photos/data/photos_models.dart';
import 'package:commandvibe/features/photos/ui/day_photos_view_model.dart';
import 'package:commandvibe/features/photos/ui/submit_sheet.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// My photo of one day, kept live: the way to add it, to see it and to change it.
class MyPhotoCard extends StatefulWidget {
  const MyPhotoCard({super.key, required this.groupId, required this.dayIndex});

  final String groupId;
  final int dayIndex;

  @override
  State<MyPhotoCard> createState() => _MyPhotoCardState();
}

class _MyPhotoCardState extends State<MyPhotoCard> {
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
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final day = viewModel.day;
        if (day == null) {
          return const SizedBox.shrink();
        }
        return MyPhotoSection(
          day: day,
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
            // The waiting cards and the day's chip follow progress; realtime may be late or down.
            if (context.mounted) {
              await context
                  .getInheritedWidgetOfExactType<GroupLiveScope>()
                  ?.live
                  .progress
                  .reload();
            }
          },
        );
      },
    );
  }
}

/// Pure presentation of my part of one day; the card above feeds it. Others' photos live in the feed.
class MyPhotoSection extends StatelessWidget {
  const MyPhotoSection({
    super.key,
    required this.day,
    required this.loadFailed,
    required this.onSubmit,
    required this.onOpen,
    required this.onImageFailed,
  });

  final DaySubmissions day;
  final bool loadFailed;
  final VoidCallback onSubmit;
  final void Function(SubmissionItem item) onOpen;
  final VoidCallback onImageFailed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final mine = day.mine;
    if (mine == null && !day.canSubmit) {
      return const SizedBox.shrink();
    }
    return GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          if (mine == null) ...[
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: AppButton.primary(
                key: const Key('submit-photo'),
                label: l10n.photoSubmit,
                icon: Icons.photo_camera_outlined,
                onPressed: onSubmit,
              ),
            ),
            if (day.revealed) Text(l10n.photoLateHint),
          ] else ...[
            _photo(context, l10n, mine),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Chip(
                  avatar: const Icon(Icons.check_circle_outline),
                  label: Text(l10n.photoDone),
                ),
                // After the reveal everyone has seen it, so it stays.
                if (!day.revealed && !mine.isHidden)
                  OutlinedButton.icon(
                    key: const Key('replace-photo'),
                    onPressed: onSubmit,
                    icon: const Icon(Icons.edit_outlined),
                    label: Text(l10n.photoReplace),
                  ),
                if (mine.isHidden) Text(l10n.photoHiddenBadge),
              ],
            ),
          ],
          if (loadFailed) FormMessage(l10n.networkError),
        ],
      ),
    );
  }

  Widget _photo(
    BuildContext context,
    AppLocalizations l10n,
    SubmissionItem mine,
  ) => GestureDetector(
    key: const Key('my-photo'),
    onTap: () => onOpen(mine),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: AspectRatio(
        aspectRatio: 4 / 3,
        child: LayoutBuilder(
          builder: (context, constraints) => Image.network(
            (mine.photoUrl ?? mine.blurUrl).toString(),
            fit: BoxFit.cover,
            cacheWidth:
                (constraints.maxWidth * MediaQuery.devicePixelRatioOf(context))
                    .round(),
            semanticLabel: l10n.photoOf(mine.displayName),
            errorBuilder: (context, error, stack) {
              WidgetsBinding.instance.addPostFrameCallback(
                (_) => onImageFailed(),
              );
              return const ColoredBox(color: Colors.black26);
            },
          ),
        ),
      ),
    ),
  );
}
