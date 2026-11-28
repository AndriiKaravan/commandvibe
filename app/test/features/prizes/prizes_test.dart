import 'package:commandvibe/features/prizes/data/prizes_models.dart';
import 'package:commandvibe/features/prizes/ui/prizes_card.dart';
import 'package:commandvibe/features/prizes/ui/prizes_editor.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pump(WidgetTester tester, Prizes prizes) => tester.pumpWidget(
  MaterialApp(
    locale: const Locale('uk'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: PrizesCard(prizes: prizes)),
  ),
);

void main() {
  group('Prizes', () {
    test('should read names and the switch', () {
      final prizes = Prizes.fromJson({
        'hidden': false,
        'showNow': true,
        'places': ['Сертифікат', 'Кіно'],
        'sympathy': 'Торт',
      });

      expect(prizes.places, ['Сертифікат', 'Кіно']);
      expect(prizes.sympathy, 'Торт');
      expect(prizes.fastest, isNull);
      expect(prizes.isEmpty, isFalse);
    });

    test('should read a surprise kept for the final', () {
      final prizes = Prizes.fromJson({'hidden': true, 'showNow': false});
      expect(prizes.hidden, isTrue);
      expect(prizes.places, isEmpty);
    });
  });

  group('PrizesCard', () {
    testWidgets('should list the places and nominations that have a prize', (
      tester,
    ) async {
      await _pump(
        tester,
        const Prizes(places: ['Сертифікат', 'Кіно'], sympathy: 'Торт'),
      );

      expect(find.text('1 місце: Сертифікат'), findsOneWidget);
      expect(find.text('2 місце: Кіно'), findsOneWidget);
      expect(find.textContaining('Торт'), findsOneWidget);
      expect(find.textContaining('3 місце'), findsNothing);
    });

    testWidgets('should tease a surprise when the prizes are hidden', (
      tester,
    ) async {
      await _pump(tester, const Prizes(hidden: true));
      expect(find.textContaining('сюрприз'), findsOneWidget);
    });

    testWidgets('should show nothing without prizes', (tester) async {
      await _pump(tester, const Prizes());
      expect(find.byType(Card), findsNothing);
      expect(find.byKey(const Key('prizes-card')), findsNothing);
    });
  });

  group('PrizesForm', () {
    testWidgets(
      'should send the named prizes and the switch, skipping blanks',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final saved = <Prizes>[];
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('uk'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: PrizesForm(
                initial: const Prizes(),
                onSave: (prizes) async => saved.add(prizes),
              ),
            ),
          ),
        );

        await tester.enterText(
          find.byKey(const Key('prize-place-0')),
          ' Сертифікат ',
        );
        await tester.enterText(find.byKey(const Key('prize-place-2')), 'Кава');
        await tester.enterText(find.byKey(const Key('prize-sympathy')), '   ');
        await tester.tap(find.byKey(const Key('prize-show-now')));
        await tester.ensureVisible(find.byKey(const Key('prize-save')));
        await tester.tap(find.byKey(const Key('prize-save')));
        await tester.pumpAndSettle();

        expect(saved.single.places, ['Сертифікат', 'Кава']);
        expect(saved.single.sympathy, isNull);
        expect(saved.single.showNow, isTrue);
        expect(find.text('Призи збережено'), findsOneWidget);
      },
    );
  });
}
