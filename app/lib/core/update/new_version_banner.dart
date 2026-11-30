import 'package:commandvibe/core/design/app_banner.dart';
import 'package:commandvibe/core/design/app_button.dart';
import 'package:commandvibe/core/design/tokens.dart';
import 'package:commandvibe/core/update/build_watch.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// Offers to reload a tab that runs an older build than the server has; gone while the build is current.
class NewVersionBanner extends StatelessWidget {
  const NewVersionBanner({
    super.key,
    required this.watch,
    required this.onReload,
  });

  final BuildWatch watch;
  final VoidCallback onReload;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: watch,
    builder: (context, _) {
      if (!watch.isStale) {
        return const SizedBox.shrink();
      }
      final l10n = AppLocalizations.of(context);
      return Align(
        alignment: Alignment.topCenter,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: AppBanner(
                message: l10n.newVersionText,
                actions: [
                  AppButton.primary(
                    key: const Key('new-version-reload'),
                    label: l10n.newVersionReload,
                    onPressed: onReload,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
