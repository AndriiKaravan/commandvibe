import 'package:commandvibe/core/analytics/app_analytics.dart';
import 'package:commandvibe/core/analytics/consent_banner.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Port implements AnalyticsPort {
  @override
  Future<void> setCollection(bool enabled) async {}

  @override
  Future<void> log(String name) async {}
}

void main() {
  group('ConsentBanner', () {
    late AppAnalytics analytics;

    Future<void> pump(WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      analytics = AppAnalytics.load(
        _Port(),
        await SharedPreferences.getInstance(),
      );
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('uk'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: ConsentBanner(analytics: analytics)),
        ),
      );
    }

    testWidgets('should ask until the person answers, then go away', (
      tester,
    ) async {
      await pump(tester);
      expect(find.byKey(const Key('analytics-accept')), findsOneWidget);

      await tester.tap(find.byKey(const Key('analytics-accept')));
      await tester.pump();

      expect(analytics.choice, AnalyticsChoice.granted);
      expect(find.byKey(const Key('analytics-accept')), findsNothing);
    });

    testWidgets('should record a decline', (tester) async {
      await pump(tester);
      await tester.tap(find.byKey(const Key('analytics-decline')));
      await tester.pump();

      expect(analytics.choice, AnalyticsChoice.denied);
      expect(find.byKey(const Key('analytics-decline')), findsNothing);
    });
  });
}
