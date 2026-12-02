import 'package:commandvibe/features/feed/data/feed_models.dart';
import 'package:flutter/material.dart';

/// Thumbnails of one person's photos, three or more to a row as in a photo profile.
class FeedGrid extends StatelessWidget {
  const FeedGrid({
    super.key,
    required this.items,
    required this.controller,
    required this.hasMore,
    required this.onOpen,
    required this.onImageFailed,
  });

  final List<FeedItem> items;
  final ScrollController controller;
  final bool hasMore;
  final void Function(FeedItem item) onOpen;
  final VoidCallback onImageFailed;

  static const _spacing = 4.0;
  static const _thumbnailWidth = 120.0;

  @override
  Widget build(BuildContext context) => CustomScrollView(
    controller: controller,
    slivers: [
      SliverPadding(
        padding: const EdgeInsets.all(16),
        sliver: SliverGrid.builder(
          gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: _thumbnailWidth * 1.4,
            mainAxisSpacing: _spacing,
            crossAxisSpacing: _spacing,
          ),
          itemCount: items.length,
          itemBuilder: (context, index) => _Thumbnail(
            key: const Key('feed-grid-tile'),
            item: items[index],
            onTap: () => onOpen(items[index]),
            onImageFailed: onImageFailed,
          ),
        ),
      ),
      if (hasMore)
        const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          ),
        ),
    ],
  );
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({
    super.key,
    required this.item,
    required this.onTap,
    required this.onImageFailed,
  });

  final FeedItem item;
  final VoidCallback onTap;
  final VoidCallback onImageFailed;

  @override
  Widget build(BuildContext context) {
    final photo = item.photo;
    final url = photo.photoUrl ?? photo.blurUrl;
    final likes = photo.photoUrl == null ? 0 : photo.likes.count;
    return Semantics(
      label: photo.displayName,
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Stack(
            fit: StackFit.expand,
            children: [
              LayoutBuilder(
                builder: (context, constraints) => Image.network(
                  url.toString(),
                  fit: BoxFit.cover,
                  cacheWidth:
                      (constraints.maxWidth *
                              MediaQuery.devicePixelRatioOf(context))
                          .round(),
                  errorBuilder: (context, error, stack) {
                    WidgetsBinding.instance.addPostFrameCallback(
                      (_) => onImageFailed(),
                    );
                    return const ColoredBox(color: Colors.black26);
                  },
                ),
              ),
              if (likes > 0)
                Positioned(
                  left: 6,
                  bottom: 6,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 3,
                        children: [
                          const Icon(
                            Icons.favorite,
                            size: 12,
                            color: Colors.white,
                          ),
                          Text(
                            '$likes',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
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
