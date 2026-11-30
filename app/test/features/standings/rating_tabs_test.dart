import 'package:commandvibe/core/theme/app_theme.dart';
import 'package:commandvibe/features/standings/ui/rating_tabs.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('RatingTabs', () {
    Future<void> pump(WidgetTester tester) => tester.pumpWidget(
      MaterialApp(
        locale: const Locale('uk'),
        theme: AppTheme.light(blur: false),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(
          body: RatingTabs(leaders: Text('board'), journal: Text('log')),
        ),
      ),
    );

    testWidgets('should open on the leaderboard', (tester) async {
      await pump(tester);

      expect(find.text('board'), findsOneWidget);
      expect(find.text('log'), findsNothing);
    });

    testWidgets('should show the points log on the second tab and back', (
      tester,
    ) async {
      await pump(tester);

      await tester.tap(find.text('Мій журнал балів'));
      await tester.pump();
      expect(find.text('log'), findsOneWidget);
      expect(find.text('board'), findsNothing);

      await tester.tap(find.text('Таблиця лідерів'));
      await tester.pump();
      expect(find.text('board'), findsOneWidget);
    });

    testWidgets('should open on the log when a link asks for it', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('uk'),
          theme: AppTheme.light(blur: false),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(
            body: RatingTabs(
              leaders: Text('board'),
              journal: Text('log'),
              initialIndex: 1,
            ),
          ),
        ),
      );

      expect(find.text('log'), findsOneWidget);
      expect(find.text('board'), findsNothing);
    });

    testWidgets('should keep the log built once it was opened', (tester) async {
      await pump(tester);

      await tester.tap(find.text('Мій журнал балів'));
      await tester.pump();
      await tester.tap(find.text('Таблиця лідерів'));
      await tester.pump();

      expect(find.text('log', skipOffstage: false), findsOneWidget);
      expect(find.text('log'), findsNothing);
    });
  });
}
