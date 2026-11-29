import 'package:commandvibe/features/help/help_view.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget child, {String locale = 'uk', double textScale = 1}) =>
    MaterialApp(
      locale: Locale(locale),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
        child: child,
      ),
    );

void main() {
  group('HelpView', () {
    testWidgets(
      'should explain points, the reveal, jokers, modes and Santa to a player',
      (tester) async {
        await tester.pumpWidget(
          _app(const HelpView(audience: HelpAudience.player)),
        );

        for (final heading in [
          'Бали',
          'Коли видно фото',
          'Джокери',
          'Режими гри',
          'Тайний Санта',
        ]) {
          expect(find.text(heading), findsOneWidget, reason: heading);
        }
        expect(find.textContaining('10 балів'), findsOneWidget);
        expect(find.textContaining('9:00'), findsOneWidget);
        expect(find.textContaining('3 дні'), findsOneWidget);
        // The double joker adds the base once more, nothing else.
        expect(find.textContaining('+10'), findsOneWidget);
      },
    );

    testWidgets('should walk an organizer from the start to the final', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(const HelpView(audience: HelpAudience.organizer)),
      );

      for (final heading in ['Як почати', 'Під час гри', 'Фінал і звіт']) {
        expect(find.text(heading), findsOneWidget, reason: heading);
      }
      expect(find.text('Бали'), findsNothing);
    });

    testWidgets('should speak English when the app does', (tester) async {
      await tester.pumpWidget(
        _app(const HelpView(audience: HelpAudience.player), locale: 'en'),
      );
      expect(find.text('How to play'), findsOneWidget);
      expect(find.text('Points'), findsOneWidget);
    });

    testWidgets('should scroll without overflow at 200% text on a phone', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      for (final audience in HelpAudience.values) {
        await tester.pumpWidget(
          _app(HelpView(audience: audience), textScale: 2),
        );
        expect(tester.takeException(), isNull);
      }
    });
  });
}
