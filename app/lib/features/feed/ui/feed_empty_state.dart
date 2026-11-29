import 'package:commandvibe/core/ui/status_message.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// The feed with no photos: either a filter hides them all, or nobody's photo is open yet.
class FeedEmptyState extends StatelessWidget {
  const FeedEmptyState({
    super.key,
    required this.filtered,
    required this.onClearFilter,
    required this.onOpenToday,
  });

  final bool filtered;
  final VoidCallback onClearFilter;
  final VoidCallback onOpenToday;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (filtered) {
      return StatusMessage(
        icon: Icons.filter_alt_off,
        title: l10n.feedFilteredEmpty,
        actionLabel: l10n.feedClearFilter,
        actionIcon: Icons.clear,
        onAction: onClearFilter,
      );
    }
    return StatusMessage(
      icon: Icons.photo_library_outlined,
      title: l10n.feedEmpty,
      body: l10n.feedEmptyBody,
      actionLabel: l10n.feedEmptyAction,
      actionIcon: Icons.photo_camera,
      onAction: onOpenToday,
    );
  }
}
