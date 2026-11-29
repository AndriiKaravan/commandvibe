import 'package:commandvibe/core/realtime/live_loader.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// A calm, centred note for a screen with nothing to show: what is going on and the one next step.
class StatusMessage extends StatelessWidget {
  const StatusMessage({
    super.key,
    required this.icon,
    required this.title,
    this.body,
    this.actionLabel,
    this.actionIcon,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String? body;
  final String? actionLabel;
  final IconData? actionIcon;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final label = actionLabel;
    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 32,
              backgroundColor: theme.colorScheme.secondaryContainer,
              child: Icon(
                icon,
                size: 32,
                color: theme.colorScheme.onSecondaryContainer,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            if (body case final body?) ...[
              const SizedBox(height: 8),
              Text(
                body,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            if (label != null && onAction != null) ...[
              const SizedBox(height: 20),
              FilledButton.tonalIcon(
                onPressed: onAction,
                icon: Icon(actionIcon ?? Icons.arrow_forward),
                label: Text(label),
              ),
            ],
          ],
        ),
      ),
    );
    // Inside a tab's list the height is unbounded and the list scrolls; on its own it scrolls itself.
    return LayoutBuilder(
      builder: (context, constraints) => Center(
        child: constraints.hasBoundedHeight
            ? SingleChildScrollView(child: content)
            : content,
      ),
    );
  }
}

/// What a screen shows when its data could not be read: plain words and a retry.
class LoadFailedMessage extends StatelessWidget {
  const LoadFailedMessage({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return StatusMessage(
      icon: Icons.wifi_off,
      title: l10n.loadFailedTitle,
      body: l10n.loadFailedBody,
      actionLabel: l10n.loadFailedRetry,
      actionIcon: Icons.refresh,
      onAction: onRetry,
    );
  }
}

/// What stands in for a live value that is not there yet: a spinner, or a retry once loading failed.
class LoaderStatus extends StatelessWidget {
  const LoaderStatus({super.key, required this.loader});

  final LiveLoader<Object?> loader;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: loader,
    builder: (context, _) => loader.loadFailed
        ? LoadFailedMessage(onRetry: loader.reload)
        : const Center(child: CircularProgressIndicator()),
  );
}
