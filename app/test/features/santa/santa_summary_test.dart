import 'package:commandvibe/core/theme/app_theme.dart';
import 'package:commandvibe/features/santa/data/santa_models.dart';
import 'package:commandvibe/features/santa/ui/santa_summary_card.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SantaSummaryBody', () {
    Future<void> pump(WidgetTester tester, SantaState? state) =>
        tester.pumpWidget(
          MaterialApp(
            locale: const Locale('uk'),
            theme: AppTheme.light(blur: false),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: SantaSummaryBody(state: state, onOpen: () {}),
            ),
          ),
        );

    testWidgets('should say it is not started when it is off', (tester) async {
      await pump(tester, const SantaState(enabled: false));

      expect(find.text('Не запущено'), findsOneWidget);
    });

    testWidgets('should say how many are in before the draw', (tester) async {
      await pump(tester, const SantaState(enabled: true, participants: 3));

      expect(find.text('Збір учасників: 3'), findsOneWidget);
    });

    testWidgets('should say the draw is done afterwards', (tester) async {
      await pump(
        tester,
        const SantaState(enabled: true, drawn: true, participants: 3),
      );

      expect(find.text('Жеребкування проведено'), findsOneWidget);
    });

    testWidgets('should offer the way in even before the state is known', (
      tester,
    ) async {
      await pump(tester, null);

      expect(find.text('Відкрити'), findsOneWidget);
    });
  });
}
