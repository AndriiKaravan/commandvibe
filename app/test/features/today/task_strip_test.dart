import 'package:commandvibe/features/calendar/data/calendar_models.dart';
import 'package:commandvibe/features/today/ui/task_strip.dart';
import 'package:commandvibe/features/today/ui/today_view_model.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<int> _pump(WidgetTester tester, TodayState state) async {
  var opened = 0;
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('uk'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: TaskStripBody(state: state, onOpen: () => opened++),
      ),
    ),
  );
  if (find.byType(InkWell).evaluate().isNotEmpty) {
    await tester.tap(find.byKey(const Key('task-strip')));
  }
  return opened;
}

void main() {
  group('TaskStripBody', () {
    testWidgets('should name the task of the day and lead to it', (
      tester,
    ) async {
      final opened = await _pump(
        tester,
        TodayOpen(
          dayIndex: 1,
          task: TaskItem.fromJson(const {
            'id': 't',
            'title': {'uk': 'Червоне й золоте'},
            'description': {'uk': 'Три речі'},
            'custom': false,
            'categories': <String>[],
          }),
        ),
      );

      expect(find.textContaining('Червоне й золоте'), findsOneWidget);
      expect(opened, 1);
    });

    testWidgets('should say the task is being chosen while the wheel waits', (
      tester,
    ) async {
      await _pump(
        tester,
        const TodayWaiting(
          dayIndex: 1,
          pickerMemberId: 'm1',
          deadline: null,
          isMyTurn: true,
        ),
      );

      expect(find.byKey(const Key('task-strip')), findsOneWidget);
    });

    testWidgets('should stay out of the way before the game and after it', (
      tester,
    ) async {
      await _pump(tester, const TodayNotConfigured());

      expect(find.byKey(const Key('task-strip')), findsNothing);
    });
  });
}
