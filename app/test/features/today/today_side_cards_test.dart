import 'package:commandvibe/core/design/tokens.dart';
import 'package:commandvibe/core/theme/app_theme.dart';
import 'package:commandvibe/features/progress/data/progress_models.dart';
import 'package:commandvibe/features/standings/data/standings_models.dart';
import 'package:commandvibe/features/today/ui/mini_calendar_card.dart';
import 'package:commandvibe/features/today/ui/team_rating_card.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _screens = {'a phone': Size(375, 800), 'a laptop': Size(1440, 900)};

Future<void> _pump(WidgetTester tester, Widget child, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('uk'),
      theme: AppTheme.light(blur: false),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: SingleChildScrollView(child: child)),
    ),
  );
}

Standings _standings({required int myRank}) => Standings(
  items: [
    for (var i = 1; i <= 8; i++)
      StandingItem(
        memberId: 'm$i',
        displayName: 'Гравець $i',
        points: 200 - i * 10,
        rank: i,
        mine: i == myRank,
      ),
  ],
  me: MyPlace(rank: myRank, points: 200 - myRank * 10, toNext: 10),
);

GameProgress _progress({bool playing = true}) => GameProgress(
  days: [
    for (var i = 0; i < 14; i++)
      DayProgress(
        dayIndex: i,
        done: 5,
        total: 12,
        mine: playing ? i < 4 : null,
      ),
  ],
  currentDay: 4,
  serverTime: DateTime.utc(2026, 12, 5),
);

void main() {
  group('TeamRatingCard', () {
    for (final MapEntry(key: name, value: size) in _screens.entries) {
      testWidgets(
        'should show the five leaders and open the whole rating on $name',
        (tester) async {
          var opened = 0;
          await _pump(
            tester,
            TeamRatingCard(
              standings: _standings(myRank: 3),
              onOpenRating: () => opened++,
            ),
            size,
          );

          for (var i = 1; i <= 5; i++) {
            expect(find.text('Гравець $i'), findsOneWidget);
          }
          expect(find.text('Гравець 6'), findsNothing);
          await tester.tap(find.text('Весь рейтинг'));
          expect(opened, 1);
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets(
      'should show the viewer below the leaders when they are further down',
      (tester) async {
        await _pump(
          tester,
          TeamRatingCard(standings: _standings(myRank: 7), onOpenRating: () {}),
          _screens['a laptop']!,
        );

        expect(find.text('Гравець 5'), findsOneWidget);
        expect(find.text('Гравець 7'), findsOneWidget);
        expect(find.text('Гравець 6'), findsNothing);
      },
    );

    testWidgets('should say nothing before anyone has points', (tester) async {
      await _pump(
        tester,
        TeamRatingCard(
          standings: const Standings(items: [], me: null),
          onOpenRating: () {},
        ),
        _screens['a laptop']!,
      );

      expect(find.text('Весь рейтинг'), findsNothing);
    });
  });

  group('MiniCalendarCard', () {
    for (final MapEntry(key: name, value: size) in _screens.entries) {
      testWidgets(
        'should show every day of the game and open the calendar on $name',
        (tester) async {
          var opened = 0;
          await _pump(
            tester,
            MiniCalendarCard(
              progress: _progress(),
              onOpenCalendar: () => opened++,
            ),
            size,
          );

          for (var day = 1; day <= 14; day++) {
            expect(find.byKey(Key('mini-day-$day')), findsOneWidget);
          }
          await tester.tap(find.text('Відкрити календар'));
          expect(opened, 1);
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets('should tell done days, today and the days ahead apart', (
      tester,
    ) async {
      await _pump(
        tester,
        MiniCalendarCard(progress: _progress(), onOpenCalendar: () {}),
        _screens['a laptop']!,
      );

      // Four days with my photo are ticked, today is marked, only the days after it are locked.
      expect(find.byIcon(Icons.check), findsNWidgets(4));
      expect(find.byIcon(Icons.lock_outline), findsNWidgets(9));
      expect(
        find.descendant(
          of: find.byKey(const Key('mini-day-5')),
          matching: find.byIcon(Icons.lock_outline),
        ),
        findsNothing,
      );
      expect(
        tester.getRect(find.byKey(const Key('mini-day-5'))).width,
        greaterThanOrEqualTo(AppSizes.touchTarget - 8),
      );
    });

    testWidgets(
      'should not lock the past days of an organizer who does not play',
      (tester) async {
        await _pump(
          tester,
          MiniCalendarCard(
            progress: _progress(playing: false),
            onOpenCalendar: () {},
          ),
          _screens['a laptop']!,
        );

        // The server sends no photo flags to a non-player: nothing is ticked, and only the days after today are locked.
        expect(find.byIcon(Icons.check), findsNothing);
        expect(find.byIcon(Icons.lock_outline), findsNWidgets(9));
        for (var day = 1; day <= 4; day++) {
          expect(
            find.descendant(
              of: find.byKey(Key('mini-day-$day')),
              matching: find.byIcon(Icons.lock_outline),
            ),
            findsNothing,
          );
        }
      },
    );

    testWidgets('should name each day with its state for a screen reader', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await _pump(
        tester,
        MiniCalendarCard(progress: _progress(), onOpenCalendar: () {}),
        _screens['a laptop']!,
      );

      expect(find.bySemanticsLabel('День 1, виконано'), findsOneWidget);
      expect(find.bySemanticsLabel('День 5, сьогодні'), findsOneWidget);
      expect(find.bySemanticsLabel('День 9, попереду'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('should show nothing before the game has days', (tester) async {
      await _pump(
        tester,
        MiniCalendarCard(
          progress: GameProgress(
            days: const [],
            currentDay: null,
            serverTime: DateTime.utc(2026, 12, 5),
          ),
          onOpenCalendar: () {},
        ),
        _screens['a laptop']!,
      );

      expect(find.text('Відкрити календар'), findsNothing);
    });
  });
}
