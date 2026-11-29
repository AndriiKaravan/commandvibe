import 'package:commandvibe/features/jokers/data/jokers_models.dart';
import 'package:commandvibe/features/jokers/ui/jokers_card.dart';
import 'package:commandvibe/features/jokers/ui/jokers_view_model.dart';
import 'package:commandvibe/features/standings/data/standings_models.dart';
import 'package:commandvibe/features/standings/data/standings_repository.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ks_core/testing.dart';

import 'fake_jokers_repository.dart';

class _Standings implements StandingsRepository {
  @override
  Future<Standings> standings(String groupId) async => const Standings(
    items: [
      StandingItem(
        memberId: 'me',
        displayName: 'Ira',
        points: 30,
        rank: 1,
        mine: true,
      ),
      StandingItem(
        memberId: 'm2',
        displayName: 'Taras',
        points: 20,
        rank: 2,
        mine: false,
      ),
    ],
    me: MyPlace(rank: 1, points: 30),
  );
}

void main() {
  group('JokersCardBody', () {
    late FakeJokersRepository repository;
    late JokersViewModel viewModel;

    Future<void> show(WidgetTester tester, Jokers jokers) async {
      repository = FakeJokersRepository(jokers);
      viewModel = JokersViewModel(
        repository,
        _Standings(),
        FakeRealtimeClient(),
        groupId: 'g1',
      )..start();
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('uk'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: JokersCardBody(viewModel: viewModel),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    tearDown(() => viewModel.dispose());

    testWidgets('should show the balance, the run and spend a double', (
      tester,
    ) async {
      await show(tester, aJokers());
      expect(find.text('Джокери: 1'), findsOneWidget);
      expect(find.text('Ще 2 дн. поспіль — і новий джокер'), findsOneWidget);
      await tester.tap(find.byKey(const Key('joker-double')));
      await tester.pump();
      expect(repository.uses.single.$1, JokerKind.double);
    });

    testWidgets('should give a joker to the player picked in the sheet', (
      tester,
    ) async {
      await show(tester, aJokers());
      await tester.tap(find.byKey(const Key('joker-gift')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Taras'));
      await tester.pumpAndSettle();
      expect(repository.uses.single, (JokerKind.gift, 'm2'));
    });

    testWidgets('should only explain how to earn one when there is none', (
      tester,
    ) async {
      await show(tester, aJokers(available: 0, nextIn: 3));
      expect(find.byKey(const Key('joker-double')), findsNothing);
      expect(find.textContaining('3 дн. поспіль'), findsOneWidget);
    });
  });
}
