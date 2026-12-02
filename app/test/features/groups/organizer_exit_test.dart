import 'package:commandvibe/features/groups/ui/organizer_exit.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<List<String>> _pump(WidgetTester tester, {bool back = true}) async {
  final done = <String>[];
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('uk'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: OrganizerExitBody(
          onBack: back ? () => done.add('back') : null,
          onSignOut: () async => done.add('signed out'),
        ),
      ),
    ),
  );
  return done;
}

void main() {
  group('OrganizerExitBody', () {
    testWidgets('should lead back to the start', (tester) async {
      final done = await _pump(tester);

      await tester.tap(find.byKey(const Key('organizer-back')));

      expect(done, ['back']);
    });

    testWidgets('should sign out only after the person confirms', (
      tester,
    ) async {
      final done = await _pump(tester);

      await tester.tap(find.byKey(const Key('organizer-sign-out')));
      await tester.pumpAndSettle();
      expect(done, isEmpty);
      expect(find.text('Вийти з акаунта?'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Вийти'));
      await tester.pumpAndSettle();

      expect(done, ['signed out']);
    });

    testWidgets('should offer only the way out where there is nowhere back', (
      tester,
    ) async {
      await _pump(tester, back: false);

      expect(find.byKey(const Key('organizer-back')), findsNothing);
      expect(find.byKey(const Key('organizer-sign-out')), findsOneWidget);
    });
  });
}
