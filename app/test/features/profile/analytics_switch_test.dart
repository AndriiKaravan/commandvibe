import 'package:commandvibe/core/analytics/app_analytics.dart';
import 'package:commandvibe/features/profile/analytics_switch.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Port implements AnalyticsPort {
  @override
  Future<void> setCollection(bool enabled) async {}

  @override
  Future<void> setAdsMeasurement(bool granted) async {}

  @override
  Future<void> setRole(String? role) async {}

  @override
  Future<void> log(String name) async {}
}

void main() {
  group('AnalyticsSwitch', () {
    testWidgets('should follow and change the person’s choice', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final analytics = AppAnalytics.load(
        _Port(),
        await SharedPreferences.getInstance(),
      );
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('uk'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: AnalyticsSwitch(analytics: analytics)),
        ),
      );
      expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);

      await tester.tap(find.byKey(const Key('analytics-switch')));
      await tester.pump();
      expect(analytics.choice, AnalyticsChoice.granted);
      expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);

      await tester.tap(find.byKey(const Key('analytics-switch')));
      await tester.pump();
      expect(analytics.choice, AnalyticsChoice.denied);
    });

    for (final (ads, title) in [
      (true, 'Статистика і вимірювання реклами'),
      (false, 'Безіменна статистика використання'),
    ]) {
      testWidgets('should be titled "$title" when ads measured: $ads', (
        tester,
      ) async {
        SharedPreferences.setMockInitialValues({});
        final analytics = AppAnalytics.load(
          _Port(),
          await SharedPreferences.getInstance(),
          adsMeasurement: ads,
        );
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('uk'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: AnalyticsSwitch(analytics: analytics)),
          ),
        );

        expect(find.text(title), findsOneWidget);
      });
    }
  });
}
