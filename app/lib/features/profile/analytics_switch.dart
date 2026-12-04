import 'package:commandvibe/core/analytics/app_analytics.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// Where the person can change their mind about usage statistics (and, on Android, ad measurement).
class AnalyticsSwitch extends StatelessWidget {
  const AnalyticsSwitch({super.key, required this.analytics});

  final AppAnalytics analytics;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: analytics,
    builder: (context, _) => SwitchListTile(
      key: const Key('analytics-switch'),
      contentPadding: EdgeInsets.zero,
      title: Text(
        analytics.measuresAds
            ? AppLocalizations.of(context).analyticsSwitchTitleAds
            : AppLocalizations.of(context).analyticsSwitchTitle,
      ),
      value: analytics.choice == AnalyticsChoice.granted,
      onChanged: (on) => on ? analytics.grant() : analytics.deny(),
    ),
  );
}
