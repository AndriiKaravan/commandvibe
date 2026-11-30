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
      return SafeArea(
        top: false,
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
      );
    },
  );
}

/// The page with the consent question under it: while the banner is there the page ends above it, so
/// nothing is covered, and when it is answered the page takes the room back.
class ConsentFrame extends StatelessWidget {
  const ConsentFrame({
    super.key,
    required this.analytics,
    required this.child,
    this.hidden = false,
  });

  final AppAnalytics analytics;
  final Widget child;

  /// A screen with nobody to answer, such as a TV in a meeting room, shows no question.
  final bool hidden;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: analytics,
    builder: (context, _) {
      final asking = !hidden && analytics.choice == AnalyticsChoice.unknown;
      // The same widgets whether the banner is there or not: a different parent would rebuild the
      // whole app under it, and the person would lose what they had typed.
      return Column(
        children: [
          Expanded(
            // The banner takes the bottom inset, so the page must not pad for it as well.
            child: MediaQuery.removePadding(
              context: context,
              removeBottom: asking,
              child: child,
            ),
          ),
          if (asking) ConsentBanner(analytics: analytics),
        ],
      );
    },
  );
}
