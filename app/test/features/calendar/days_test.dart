import 'package:commandvibe/features/calendar/data/calendar_models.dart';
import 'package:commandvibe/features/calendar/ui/day_state.dart';
import 'package:commandvibe/features/calendar/ui/days_summary.dart';
import 'package:commandvibe/features/calendar/ui/days_view.dart';
import 'package:commandvibe/features/calendar/ui/doors_grid.dart';
import 'package:commandvibe/features/progress/data/progress_models.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

final _reveal = DateTime.utc(2026, 12, 3, 7);

void main() {
  group('dayCellState', () {
    DayCellState state(DayState day, bool? mine, DateTime now) =>
        dayCellState(state: day, mine: mine, now: now, revealAt: _reveal);

    final before = _reveal.subtract(const Duration(hours: 1));

    test('should keep a day that has not opened closed', () {
      expect(state(DayState.closed, false, before), DayCellState.closed);
      expect(state(DayState.picking, false, before), DayCellState.closed);
    });

    test('should offer an open day the player has not done', () {
      expect(state(DayState.open, false, before), DayCellState.canStillDo);
    });

    test(
      'should still offer it after the reveal, late completion is allowed',
      () {
        expect(
          state(DayState.open, false, _reveal.add(const Duration(days: 1))),
          DayCellState.canStillDo,
        );
      },
    );

    test('should mark a done day until its photos open', () {
      expect(state(DayState.open, true, before), DayCellState.doneOnTime);
    });

    test('should switch to revealed exactly at the reveal time', () {
      expect(state(DayState.open, true, _reveal), DayCellState.revealed);
      expect(
        state(
          DayState.open,
          true,
          _reveal.subtract(const Duration(milliseconds: 1)),
        ),
        DayCellState.doneOnTime,
      );
    });

    test('should give an organizer who does not play no personal state', () {
      expect(state(DayState.open, null, before), DayCellState.open);
      expect(state(DayState.open, null, _reveal), DayCellState.revealed);
    });

    test('should treat a missing reveal time as not yet revealed', () {
      expect(
        dayCellState(
          state: DayState.open,
          mine: true,
          now: _reveal,
          revealAt: null,
        ),
        DayCellState.doneOnTime,
      );
    });
  });

  group('defaultInspectorDay', () {
    CalendarDay day(int index, DayState state) => CalendarDay(
      dayIndex: index,
      date: '2026-12-0${index + 1}',
      opensAt: DateTime.utc(2026, 12, index + 1, 7),
      state: state,
    );

    GameProgress at(int current) => GameProgress(
      currentDay: current,
      serverTime: DateTime.utc(2026, 12, 3, 10),
      days: const [],
    );

    final days = [
      day(0, DayState.open),
      day(1, DayState.open),
      day(2, DayState.closed),
    ];

    test('should show today when the game is on', () {
      expect(defaultInspectorDay(days, at(1))?.dayIndex, 1);
    });

    test('should show the last day when the game is over', () {
      expect(defaultInspectorDay(days, at(5))?.dayIndex, 2);
    });

    test(
      'should show the last opened day while nothing says which is today',
      () {
        expect(defaultInspectorDay(days, null)?.dayIndex, 1);
      },
    );

    test('should show nothing while every day is still closed', () {
      expect(defaultInspectorDay([day(0, DayState.closed)], null), isNull);
    });

    test('should show nothing for a game with no days', () {
      expect(defaultInspectorDay(const [], at(0)), isNull);
    });
  });

  group('DoorsGrid', () {
    CalendarDay day(int index, DayState state) => CalendarDay(
      dayIndex: index,
      date: '2026-12-0${index + 1}',
      opensAt: DateTime.utc(2026, 12, index + 1, 7),
      state: state,
      revealAt: DateTime.utc(2026, 12, index + 3, 7),
    );

    Future<List<int>> pumpGrid(
      WidgetTester tester, {
      required List<CalendarDay> days,
      required GameProgress progress,
    }) async {
      final tapped = <int>[];
      tester.view.physicalSize = const Size(500, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('uk'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: DoorsGrid(
              days: days,
              progress: progress,
              now: DateTime.utc(2026, 12, 3, 10),
              onOpen: (d) => tapped.add(d.dayIndex),
            ),
          ),
        ),
      );
      return tapped;
    }

    GameProgress progress(Map<int, bool?> mine) => GameProgress(
      currentDay: 1,
      serverTime: DateTime.utc(2026, 12, 3, 10),
      days: [
        for (final entry in mine.entries)
          DayProgress(
            dayIndex: entry.key,
            done: 1,
            total: 2,
            mine: entry.value,
          ),
      ],
    );

    testWidgets('should draw a door for every day with its state', (
      tester,
    ) async {
      await pumpGrid(
        tester,
        days: [
          day(0, DayState.open),
          day(1, DayState.open),
          day(2, DayState.closed),
        ],
        progress: progress({0: true, 1: false, 2: false}),
      );

      expect(find.byKey(const Key('door-0')), findsOneWidget);
      expect(find.byKey(const Key('door-1')), findsOneWidget);
      expect(find.byKey(const Key('door-2')), findsOneWidget);
      expect(find.byIcon(Icons.lock), findsOneWidget);
      expect(find.byIcon(Icons.check_circle), findsNothing);
      expect(find.byIcon(Icons.photo_library), findsOneWidget);
      expect(find.byIcon(Icons.add_a_photo), findsOneWidget);
    });

    testWidgets('should not open a closed door', (tester) async {
      final tapped = await pumpGrid(
        tester,
        days: [day(0, DayState.closed)],
        progress: progress({0: false}),
      );

      await tester.tap(find.byKey(const Key('door-0')));

      expect(tapped, isEmpty);
    });

    testWidgets('should open an open door', (tester) async {
      final tapped = await pumpGrid(
        tester,
        days: [day(0, DayState.open)],
        progress: progress({0: false}),
      );

      await tester.tap(find.byKey(const Key('door-0')));

      expect(tapped, [0]);
    });
  });

  group('Day cards', () {
    CalendarDay day(int index, DayState state, {TaskItem? task}) => CalendarDay(
      dayIndex: index,
      date: '2026-12-0${index + 1}',
      opensAt: DateTime.utc(2026, 12, index + 1, 7),
      state: state,
      task: task,
      revealAt: DateTime.utc(2026, 12, index + 3, 7),
    );

    const task = TaskItem(
      title: TaskText(uk: 'Найсмішніша чашка'),
      description: TaskText(uk: 'Сфотографуй чашку'),
      custom: false,
      categories: [],
    );

    Future<void> pump(
      WidgetTester tester,
      Widget child, {
      Size size = const Size(1000, 900),
    }) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('uk'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: SingleChildScrollView(child: child)),
        ),
      );
    }

    GameProgress progress() => GameProgress(
      currentDay: 1,
      serverTime: DateTime.utc(2026, 12, 3, 10),
      days: const [
        DayProgress(dayIndex: 0, done: 1, total: 2, mine: true),
        DayProgress(dayIndex: 1, done: 1, total: 2, mine: false),
        DayProgress(dayIndex: 2, done: 0, total: 2, mine: false),
      ],
    );

    testWidgets('should name the day, its task and its state on a card', (
      tester,
    ) async {
      await pump(
        tester,
        DoorsGrid(
          days: [
            day(0, DayState.open, task: task),
            day(1, DayState.open),
            day(2, DayState.closed),
          ],
          progress: progress(),
          now: DateTime.utc(2026, 12, 3, 10),
          onOpen: (_) {},
        ),
      );

      expect(find.text('День 1'), findsOneWidget);
      expect(find.text('Найсмішніша чашка'), findsOneWidget);
      expect(find.text('Ще зачинено'), findsOneWidget);
      expect(find.text('Ще можна виконати'), findsOneWidget);
    });

    testWidgets('should open a day when a screen reader taps its card', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      CalendarDay? opened;
      await pump(
        tester,
        DoorsGrid(
          days: [day(0, DayState.open), day(1, DayState.open)],
          progress: progress(),
          now: DateTime.utc(2026, 12, 3, 10),
          onOpen: (d) => opened = d,
        ),
      );

      tester.semantics.tap(find.semantics.byLabel(RegExp('День 2')));
      await tester.pump();

      expect(opened?.dayIndex, 1);
      handle.dispose();
    });

    testWidgets('should mark today with a label of its own', (tester) async {
      await pump(
        tester,
        DoorsGrid(
          days: [day(0, DayState.open), day(1, DayState.open)],
          progress: progress(),
          now: DateTime.utc(2026, 12, 3, 10),
          onOpen: (_) {},
        ),
      );

      expect(find.text('Сьогодні'), findsOneWidget);
    });

    testWidgets('should lay cards out in more columns on a wide page', (
      tester,
    ) async {
      final days = [for (var i = 0; i < 6; i++) day(i, DayState.closed)];
      await pump(
        tester,
        DoorsGrid(
          days: days,
          progress: null,
          now: DateTime.utc(2026, 12, 3, 10),
          onOpen: (_) {},
        ),
        size: const Size(1200, 900),
      );
      final wideRow =
          tester.getTopLeft(find.byKey(const Key('door-1'))).dy ==
          tester.getTopLeft(find.byKey(const Key('door-0'))).dy;
      expect(wideRow, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('should keep two columns on a phone without overflow', (
      tester,
    ) async {
      final days = [
        for (var i = 0; i < 6; i++) day(i, DayState.open, task: task),
      ];
      await pump(
        tester,
        DoorsGrid(
          days: days,
          progress: progress(),
          now: DateTime.utc(2026, 12, 3, 10),
          onOpen: (_) {},
        ),
        size: const Size(375, 800),
      );

      expect(tester.takeException(), isNull);
      expect(
        tester.getTopLeft(find.byKey(const Key('door-1'))).dy,
        tester.getTopLeft(find.byKey(const Key('door-0'))).dy,
      );
    });

    testWidgets('should explain the colours of the cards in a legend', (
      tester,
    ) async {
      await pump(tester, const DaysLegend());

      for (final label in [
        'Ще зачинено',
        'Відкрито',
        'Ще можна виконати',
        'Виконано',
        'Фото відкрито',
      ]) {
        expect(find.text(label), findsOneWidget);
      }
    });

    testWidgets('should sum the viewer up: days done, points and place', (
      tester,
    ) async {
      await pump(
        tester,
        DaysProgressLine(progress: progress(), points: 128, rank: 3),
      );

      expect(find.textContaining('1 з 3'), findsOneWidget);
      expect(find.textContaining('128'), findsOneWidget);
      expect(find.textContaining('3'), findsWidgets);
    });

    testWidgets('should say nothing for someone who does not play', (
      tester,
    ) async {
      await pump(
        tester,
        DaysProgressLine(
          progress: GameProgress(
            days: const [
              DayProgress(dayIndex: 0, done: 1, total: 2, mine: null),
            ],
            currentDay: 0,
            serverTime: DateTime.utc(2026, 12, 3),
          ),
          points: null,
          rank: null,
        ),
      );

      expect(find.textContaining('Ваш прогрес'), findsNothing);
    });
  });
}
