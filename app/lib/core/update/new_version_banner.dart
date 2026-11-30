import 'package:commandvibe/core/theme/app_theme.dart';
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
            padding: const EdgeInsets.all(12),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Material(
                elevation: 6,
                borderRadius: BorderRadius.circular(16),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 16,
                    runSpacing: 8,
                    children: [
                      Text(l10n.newVersionText),
                      FilledButton(
                        key: const Key('new-version-reload'),
                        style: inlineFilledButtonStyle,
                        onPressed: onReload,
                        child: Text(l10n.newVersionReload),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}
