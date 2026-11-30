import 'package:commandvibe/core/analytics/app_analytics.dart';
import 'package:commandvibe/core/design/app_banner.dart';
import 'package:commandvibe/core/design/app_button.dart';
import 'package:commandvibe/core/design/tokens.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// Asks once whether anonymous usage statistics may be collected; gone after the first answer.
class ConsentBanner extends StatelessWidget {
  const ConsentBanner({super.key, required this.analytics});

  final AppAnalytics analytics;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: analytics,
    builder: (context, _) {
      if (analytics.choice != AnalyticsChoice.unknown) {
        return const SizedBox.shrink();
      }
      final l10n = AppLocalizations.of(context);
      return Align(
        alignment: Alignment.bottomCenter,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            // Both answers are equal: the same size, one outlined and one filled.
            child: AppBanner(
              message: l10n.analyticsBannerText,
              actions: [
                AppButton.secondary(
                  key: const Key('analytics-decline'),
                  label: l10n.analyticsDecline,
                  onPressed: analytics.deny,
                ),
                AppButton.primary(
                  key: const Key('analytics-accept'),
                  label: l10n.analyticsAccept,
                  onPressed: analytics.grant,
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
