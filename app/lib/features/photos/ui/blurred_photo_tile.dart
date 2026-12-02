import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// A blurred photo with the invitation laid over it: do the task and see it now, or wait for the reveal.
class BlurredPhotoTile extends StatelessWidget {
  const BlurredPhotoTile({
    super.key,
    required this.blurUrl,
    required this.revealAt,
    required this.onImageFailed,
    this.width = 170,
    this.height = 210,
    this.lockOnly = false,
    this.radius = 18,
  });

  final Uri blurUrl;
  final DateTime revealAt;
  final VoidCallback onImageFailed;
  final double width;
  final double height;

  /// Only the lock, for a grid whose one explanation sits above it.
  final bool lockOnly;

  final double radius;

  /// Behind the words and the lock: they stay readable whatever the photo is, plain white too.
  static const _backing = Color(0x4D000000);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final local = revealAt.toLocal();
    final date = DateFormat.MMMMd(locale).format(local);
    final time = DateFormat('H:mm', locale).format(local);
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: width,
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.network(
              blurUrl.toString(),
              fit: BoxFit.cover,
              errorBuilder: (context, error, stack) {
                WidgetsBinding.instance.addPostFrameCallback(
                  (_) => onImageFailed(),
                );
                return const ColoredBox(color: Colors.black26);
              },
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.black26, Colors.black54],
                ),
              ),
            ),
            const Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: EdgeInsets.all(8),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: _backing,
                    shape: BoxShape.circle,
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(6),
                    child: Icon(
                      Icons.lock_outline,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ),
            ),
            if (!lockOnly)
              Padding(
                padding: const EdgeInsets.all(12),
                // A small tile scales its words down instead of overflowing.
                child: LayoutBuilder(
                  builder: (context, constraints) => FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.bottomLeft,
                    child: SizedBox(
                      width: constraints.maxWidth,
                      child: Align(
                        alignment: Alignment.bottomLeft,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: _backing,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.photoBlurTitle,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  l10n.photoBlurReveal(date, time),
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
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
