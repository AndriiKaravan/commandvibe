import 'package:commandvibe/features/calendar/ui/custom_task_sheet.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CustomTaskSheet', () {
    Future<void> pump(WidgetTester tester) => tester.pumpWidget(
      const MaterialApp(
        locale: Locale('uk'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: CustomTaskSheet()),
      ),
    );

    testWidgets('should mark both empty fields under themselves', (
      tester,
    ) async {
      await pump(tester);

      await tester.enterText(find.byKey(const Key('own-title')), '   ');
      await tester.tap(find.byKey(const Key('own-save')));
      await tester.pump();

      expect(find.text('Заповни це поле'), findsNWidgets(2));
    });

    testWidgets('should only flag the field that is wrong', (tester) async {
      await pump(tester);

      await tester.enterText(find.byKey(const Key('own-title')), 'Чашка');
      await tester.tap(find.byKey(const Key('own-save')));
      await tester.pump();

      expect(find.text('Заповни це поле'), findsOneWidget);
    });
  });
}
