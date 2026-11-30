import 'package:commandvibe/core/design/tokens.dart';
import 'package:flutter/material.dart';

enum AppBannerTone { info, success, warning }

/// A short message with the answers to it; actions wrap under the text when the screen is narrow.
class AppBanner extends StatelessWidget {
  const AppBanner({
    super.key,
    required this.message,
    this.actions = const [],
    this.tone = AppBannerTone.info,
  });

  final String message;
  final List<Widget> actions;
  final AppBannerTone tone;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final (icon, color) = switch (tone) {
      AppBannerTone.info => (Icons.info_outline, glass.accent),
      AppBannerTone.success => (Icons.check_circle_outline, glass.success),
      AppBannerTone.warning => (Icons.warning_amber_outlined, glass.warning),
    };
    return Material(
      color: glass.solidFill,
      elevation: 4,
      shadowColor: glass.shadow,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: glass.border),
        ),
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.sm,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, color: color),
                  const SizedBox(width: AppSpacing.sm),
                  Flexible(child: Text(message)),
                ],
              ),
            ),
            if (actions.isNotEmpty)
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: actions,
              ),
          ],
        ),
      ),
    );
  }
}
