import 'package:commandvibe/core/theme/app_theme.dart';
import 'package:commandvibe/features/standings/data/standings_models.dart';
import 'package:commandvibe/features/standings/ui/your_place_card.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

StandingItem _item(String id, int points, int rank, {bool mine = false}) =>
    StandingItem(
      memberId: id,
      displayName: id,
      points: points,
      rank: rank,
      mine: mine,
    );

Future<void> _pump(WidgetTester tester, Standings? standings) =>
    tester.pumpWidget(
      MaterialApp(
        locale: const Locale('uk'),
        theme: AppTheme.light(blur: false),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: YourPlaceCard(standings: standings)),
      ),
    );

void main() {
  group('YourPlaceCard', () {
    testWidgets('should say the place, the points and the gap to the next', (
      tester,
    ) async {
      await _pump(
        tester,
        Standings(
          items: [
            _item('Anna', 30, 1),
            _item('Boris', 20, 2),
            _item('Dmytro', 14, 3, mine: true),
          ],
          me: const MyPlace(rank: 3, points: 14, toNext: 6),
        ),
      );

      expect(find.text('Ваша позиція: 3 місце'), findsOneWidget);
      expect(find.text('14 б.'), findsOneWidget);
      expect(find.textContaining('до 2-го — 6'), findsOneWidget);
    });

    testWidgets('should say the leader is ahead of everyone, with no gap', (
      tester,
    ) async {
      await _pump(
        tester,
        Standings(
          items: [_item('Anna', 30, 1, mine: true)],
          me: const MyPlace(rank: 1, points: 30),
        ),
      );

      expect(find.text('Ваша позиція: 1 місце'), findsOneWidget);
      expect(find.byKey(const Key('place-leader')), findsOneWidget);
    });

    testWidgets('should draw nothing for an organizer who does not play', (
      tester,
    ) async {
      await _pump(tester, Standings(items: [_item('Anna', 30, 1)], me: null));

      expect(find.textContaining('Ваша позиція'), findsNothing);
    });

    testWidgets('should draw nothing before there is anything to show', (
      tester,
    ) async {
      await _pump(tester, null);

      expect(find.byType(Text), findsNothing);
    });
  });
}
