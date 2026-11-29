import 'package:commandvibe/features/groups/ui/personal_links_view.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PersonalLinksForm', () {
    testWidgets('should send one name per line and show a link for each', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final sent = <List<String>>[];
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('uk'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: PersonalLinksForm(
              onCreate: (names) async {
                sent.add(names);
                return [
                  for (final name in names)
                    (name: name, url: 'https://app.test/j/g_$name'),
                ];
              },
            ),
          ),
        ),
      );

      await tester.enterText(
        find.byKey(const Key('personal-names')),
        'Олена\n\n  Ігор  \n',
      );
      await tester.tap(find.byKey(const Key('personal-create')));
      await tester.pumpAndSettle();

      expect(sent.single, ['Олена', 'Ігор']);
      expect(find.text('https://app.test/j/g_Олена'), findsOneWidget);
      expect(find.byKey(const Key('personal-copy-all')), findsOneWidget);
    });

    testWidgets('should ask for at least one name', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('uk'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: PersonalLinksForm(onCreate: (_) async => const []),
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('personal-create')));
      await tester.pump();

      expect(find.text('Заповни це поле'), findsOneWidget);
    });
  });
}
