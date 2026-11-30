import 'package:commandvibe/core/analytics/app_analytics.dart';
import 'package:commandvibe/core/theme/app_theme.dart';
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
            padding: const EdgeInsets.all(12),
            child: Material(
              elevation: 6,
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 8,
                  children: [
                    Text(l10n.analyticsBannerText),
                    Wrap(
                      alignment: WrapAlignment.end,
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        OutlinedButton(
                          key: const Key('analytics-decline'),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(64, 54),
                            shape: const StadiumBorder(),
                          ),
                          onPressed: analytics.deny,
                          child: Text(l10n.analyticsDecline),
                        ),
                        FilledButton(
                          key: const Key('analytics-accept'),
                          style: inlineFilledButtonStyle,
                          onPressed: analytics.grant,
                          child: Text(l10n.analyticsAccept),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}
