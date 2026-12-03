import 'dart:math' as math;

import 'package:commandvibe/core/theme/glass_tokens.dart';
import 'package:commandvibe/features/avatars/member_avatar.dart';
import 'package:commandvibe/features/feed/data/feed_models.dart';
import 'package:commandvibe/features/likes/ui/like_button.dart';
import 'package:commandvibe/features/likes/ui/likers_sheet.dart';
import 'package:commandvibe/features/photos/ui/blurred_photo_tile.dart';
import 'package:commandvibe/features/photos/ui/photo_caption.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// Every photo of the feed is 4 wide by 3 high.
const feedPhotoRatio = 4 / 3;

/// One photo of the feed as in a photo app: who and which task, the picture across the whole width
/// (4 wide by 3 high), then the heart, the comments and "more".
class FeedCard extends StatelessWidget {
  const FeedCard({
    super.key,
    required this.item,
    required this.onOpen,
    required this.onImageFailed,
    this.onLike,
  });

  final FeedItem item;
  final VoidCallback onOpen;
  final VoidCallback onImageFailed;

  /// Gives or takes back my like; null where likes are not offered at all.
  final Future<void> Function(bool liked)? onLike;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final glass =
        Theme.of(context).extension<GlassTokens>() ?? GlassTokens.dark;
    final photo = item.photo;
    final language = Localizations.localeOf(context).languageCode;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: glass.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
            child: Row(
              spacing: 10,
              children: [
                MemberAvatar(
                  displayName: photo.displayName,
                  avatar: photo.avatar,
                  size: 34,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(photo.displayName, style: text.titleSmall),
                      Text(
                        l10n.feedDayTask(
                          item.dayIndex + 1,
                          item.taskTitle.forLanguage(language),
                        ),
                        style: text.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (photo.photoUrl != null)
            GestureDetector(
              key: const Key('feed-photo'),
              onTap: onOpen,
              child: AspectRatio(
                aspectRatio: feedPhotoRatio,
                child: LayoutBuilder(
                  builder: (context, constraints) => Image.network(
                    photo.photoUrl.toString(),
                    fit: BoxFit.cover,
                    // Cover crops a wider photo at the sides, so it is decoded by the frame's height.
                    cacheWidth:
                        (constraints.maxWidth *
                                MediaQuery.devicePixelRatioOf(context) *
                                math.max(
                                  1,
                                  photo.width / photo.height / feedPhotoRatio,
                                ))
                            .ceil(),
                    semanticLabel: l10n.photoOf(photo.displayName),
                    frameBuilder: (context, child, frame, loadedAtOnce) =>
                        loadedAtOnce
                        ? child
                        : ColoredBox(
                            color: Colors.black12,
                            child: AnimatedOpacity(
                              opacity: frame == null ? 0 : 1,
                              duration: const Duration(milliseconds: 220),
                              child: child,
                            ),
                          ),
                    errorBuilder: (context, error, stack) {
                      WidgetsBinding.instance.addPostFrameCallback(
                        (_) => onImageFailed(),
                      );
                      return const ColoredBox(color: Colors.black26);
                    },
                  ),
                ),
              ),
            )
          else
            AspectRatio(
              aspectRatio: feedPhotoRatio,
              child: BlurredPhotoTile(
                blurUrl: photo.blurUrl,
                revealAt: item.revealAt,
                onImageFailed: onImageFailed,
                width: double.infinity,
                height: double.infinity,
                radius: 0,
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 2, 4, 2),
            child: photo.photoUrl == null
                ? const SizedBox(height: 8)
                : Row(
                    children: [
                      if (onLike != null)
                        LikeButton(
                          key: ValueKey('like-${item.key}'),
                          likes: photo.likes,
                          enabled: photo.likes.canLike,
                          onToggle: onLike!,
                          onShowLikers: photo.likes.by == null
                              ? null
                              : () =>
                                    LikersSheet.show(context, photo.likes.by!),
                        ),
                      const SizedBox(width: 12),
                      InkWell(
                        key: const Key('comment-count'),
                        onTap: onOpen,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 12,
                          ),
                          child: Row(
                            spacing: 6,
                            children: [
                              const Icon(Icons.chat_bubble_outline, size: 22),
                              Text('${photo.commentCount}'),
                            ],
                          ),
                        ),
                      ),
                      const Spacer(),
                      PopupMenuButton<void>(
                        key: const Key('feed-more'),
                        tooltip: l10n.photoMore,
                        icon: const Icon(Icons.more_vert),
                        itemBuilder: (context) => [
                          PopupMenuItem<void>(
                            onTap: onOpen,
                            child: Text(l10n.feedOpenPhoto),
                          ),
                        ],
                      ),
                    ],
                  ),
          ),
          if (photo.photoUrl != null && photo.caption != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: PhotoCaption(
                author: photo.displayName,
                caption: photo.caption!,
              ),
            ),
        ],
      ),
    );
  }
}
