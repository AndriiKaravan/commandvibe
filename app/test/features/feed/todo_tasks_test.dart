import 'package:commandvibe/features/calendar/data/calendar_models.dart';
import 'package:commandvibe/features/feed/ui/todo_tasks.dart';
import 'package:commandvibe/features/progress/data/progress_models.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

CalendarDay _day(int index, {DayState state = DayState.open}) => CalendarDay(
  dayIndex: index,
  date: '2026-12-0${index + 1}',
  opensAt: DateTime.utc(2026, 12, index + 1),
  state: state,
  task: TaskItem(
    title: TaskText(uk: 'Завдання ${index + 1}'),
    description: const TaskText(uk: 'Опис, що саме сфотографувати'),
    custom: false,
    categories: const [],
  ),
);

GameProgress _progress(Map<int, bool?> mine) => GameProgress(
  days: [
    for (final entry in mine.entries)
      DayProgress(dayIndex: entry.key, done: 0, total: 3, mine: entry.value),
  ],
  currentDay: 2,
  serverTime: DateTime.utc(2026, 12, 3, 8),
);

Future<List<int>> _pump(WidgetTester tester, List<CalendarDay> days) async {
  final opened = <int>[];
  tester.view.physicalSize = const Size(375, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('uk'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: TodoTasks(
          days: days,
          today: 2,
          onOpen: (day) => opened.add(day.dayIndex),
        ),
      ),
    ),
  );
  return opened;
}

void main() {
  group('TodoTasks', () {
    test('should list the open days I have not done, newest first', () {
      final days = todoDays([
        _day(0),
        _day(1),
        _day(2),
        _day(3, state: DayState.closed),
      ], _progress({0: false, 1: true, 2: false, 3: false}));

      expect(days.map((day) => day.dayIndex), [2, 0]);
    });

    test('should list nothing for someone who does not play', () {
      expect(todoDays([_day(0)], _progress({0: null})), isEmpty);
    });

    testWidgets('should show the day number, the title and the description', (
      tester,
    ) async {
      await _pump(tester, [_day(2), _day(0)]);

      expect(find.text('3'), findsOneWidget);
      expect(find.text('Завдання 3'), findsOneWidget);
      expect(find.text('Опис, що саме сфотографувати'), findsNWidgets(2));
      expect(find.byType(FilledButton), findsNothing);
    });

    testWidgets('should open the day on a tap on its card', (tester) async {
      final opened = await _pump(tester, [_day(2), _day(0)]);

      await tester.tap(find.byKey(const Key('todo-2')));

      expect(opened, [2]);
    });

    testWidgets('should let the next card peek in and scroll to it', (
      tester,
    ) async {
      await _pump(tester, [_day(2), _day(0)]);

      final next = find.byKey(const Key('todo-0'));
      expect(tester.getTopLeft(next).dx, lessThan(375));
      expect(tester.getBottomRight(next).dx, greaterThan(375));
      await tester.drag(
        find.byKey(const Key('todo-tasks')),
        const Offset(-300, 0),
      );
      await tester.pumpAndSettle();
      expect(tester.getBottomRight(next).dx, lessThanOrEqualTo(375));
    });

    testWidgets('should give a single card the whole width', (tester) async {
      await _pump(tester, [_day(2)]);

      expect(
        tester.getSize(find.byKey(const Key('todo-2'))).width,
        greaterThan(330),
      );
    });

    testWidgets('should take no room once everything is done', (tester) async {
      await _pump(tester, []);

      expect(find.byKey(const Key('todo-tasks')), findsNothing);
    });
  });
}
