import 'package:commandvibe/core/analytics/app_analytics.dart';
import 'package:commandvibe/core/analytics/consent_banner.dart';
import 'package:commandvibe/core/design/app_banner.dart';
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
  group('ConsentBanner', () {
    late AppAnalytics analytics;

    Future<void> pump(WidgetTester tester, {bool ads = false}) async {
      SharedPreferences.setMockInitialValues({});
      analytics = AppAnalytics.load(
        _Port(),
        await SharedPreferences.getInstance(),
        adsMeasurement: ads,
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

    testWidgets('should make room for itself instead of covering the page', (
      tester,
    ) async {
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
          home: ConsentFrame(
            analytics: analytics,
            child: const Align(
              alignment: Alignment.bottomCenter,
              child: Text('last row', key: Key('last-row')),
            ),
          ),
        ),
      );

      final banner = tester.getRect(find.byType(ConsentBanner));
      final row = tester.getRect(find.byKey(const Key('last-row')));
      expect(row.bottom, lessThanOrEqualTo(banner.top));

      await tester.tap(find.byKey(const Key('analytics-decline')));
      await tester.pump();
      final freed = tester.getRect(find.byKey(const Key('last-row')));
      expect(freed.bottom, greaterThan(row.bottom));
    });

    testWidgets(
      'should keep the state of the page when the banner is answered',
      (tester) async {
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
            home: ConsentFrame(
              analytics: analytics,
              child: const Scaffold(body: TextField(key: Key('typed'))),
            ),
          ),
        );
        await tester.enterText(find.byKey(const Key('typed')), 'Олена');

        await tester.tap(find.byKey(const Key('analytics-accept')));
        await tester.pump();

        expect(find.text('Олена'), findsOneWidget);
      },
    );

    testWidgets('should leave the page whole when told to stay away', (
      tester,
    ) async {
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
          home: ConsentFrame(
            analytics: analytics,
            hidden: true,
            child: const Text('page'),
          ),
        ),
      );

      expect(find.byType(AppBanner), findsNothing);
      expect(find.text('page'), findsOneWidget);
    });

    testWidgets('should name the advertising ID where ads are measured', (
      tester,
    ) async {
      await pump(tester, ads: true);

      expect(
        find.text(
          'Допомогти покращити гру? Ми збираємо безіменну статистику дій — без імен, текстів і фото — і рекламний ідентифікатор пристрою, щоб знати, яка наша реклама спрацювала. Персональної реклами немає.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('should keep the plain wording where ads are not measured', (
      tester,
    ) async {
      await pump(tester);

      expect(
        find.text(
          'Допомогти покращити гру? Ми збираємо лише безіменну статистику дій — без імен, текстів і фото.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('should record a decline', (tester) async {
      await pump(tester);
      await tester.tap(find.byKey(const Key('analytics-decline')));
      await tester.pump();

      expect(analytics.choice, AnalyticsChoice.denied);
      expect(find.byKey(const Key('analytics-decline')), findsNothing);
    });
  });

  group('ConsentClaim', () {
    testWidgets('should draw the banner beside a rail, not under it', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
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
          home: ConsentFrame(
            analytics: analytics,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(key: Key('rail'), width: 240),
                Expanded(
                  child: ConsentClaim(
                    child: const Align(
                      alignment: Alignment.bottomCenter,
                      child: Text('last row', key: Key('last-row')),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(ConsentBanner), findsOneWidget);
      final rail = tester.getRect(find.byKey(const Key('rail')));
      final banner = tester.getRect(find.byType(ConsentBanner));
      expect(banner.left, greaterThanOrEqualTo(rail.right));
      expect(rail.height, 900);

      await tester.tap(find.byKey(const Key('analytics-decline')));
      await tester.pump();
      expect(find.byType(ConsentBanner), findsNothing);
    });

    testWidgets('should give the banner back when the page is removed', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final analytics = AppAnalytics.load(
        _Port(),
        await SharedPreferences.getInstance(),
      );
      final shown = ValueNotifier(true);
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('uk'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ConsentFrame(
            analytics: analytics,
            child: ValueListenableBuilder<bool>(
              valueListenable: shown,
              builder: (context, on, _) =>
                  on ? const ConsentClaim(child: SizedBox()) : const SizedBox(),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(ConsentBanner), findsOneWidget);

      shown.value = false;
      await tester.pump();
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.byType(ConsentBanner), findsOneWidget);
    });

    testWidgets('should not keep the banner away after a page that came and '
        'went within one frame', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final analytics = AppAnalytics.load(
        _Port(),
        await SharedPreferences.getInstance(),
      );
      final shown = ValueNotifier(true);
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('uk'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ConsentFrame(
            analytics: analytics,
            child: ValueListenableBuilder<bool>(
              valueListenable: shown,
              builder: (context, on, _) =>
                  on ? const ConsentClaim(child: SizedBox()) : const SizedBox(),
            ),
          ),
        ),
      );
      shown.value = false;
      await tester.pump();
      await tester.pump();

      expect(find.byType(ConsentBanner), findsOneWidget);
    });
  });

  group('ConsentFrame with the keyboard up', () {
    testWidgets('should give the page all the room above the keyboard', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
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
          builder: (context, child) =>
              ConsentFrame(analytics: analytics, child: child!),
          home: const Scaffold(body: SizedBox.expand(key: Key('page'))),
        ),
      );
      expect(find.byType(ConsentBanner), findsOneWidget);

      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pump();

      // The banner steps aside while the person types, so the keyboard is not counted twice.
      expect(find.byType(ConsentBanner), findsNothing);
      expect(tester.getRect(find.byKey(const Key('page'))).bottom, 500);

      tester.view.resetViewInsets();
      await tester.pump();

      expect(find.byType(ConsentBanner), findsOneWidget);
    });
  });
}
