import 'package:commandvibe/features/calendar/data/calendar_models.dart';
import 'package:commandvibe/features/calendar/ui/day_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_app.dart';

void main() {
  group('DaySheet', () {
    testWidgets('should be as tall as its task, with the button near it', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final backend = FakeBackend({
        'GET /groups/g1/days/2/submissions': (_) => {
          'dayIndex': 2,
          'revealAt': '2026-12-04T09:00:00.000Z',
          'revealed': false,
          'canSubmit': true,
          'items': <Object?>[],
          'total': 0,
          'serverTime': '2026-12-03T09:00:00.000Z',
        },
      });
      final services = await fakeServices(backend);
      final day = CalendarDay(
        dayIndex: 2,
        date: '2026-12-03',
        opensAt: DateTime.utc(2026, 12, 3, 7),
        state: DayState.open,
        task: const TaskItem(
          title: TaskText(uk: 'Упакуй подарунок'),
          description: TaskText(uk: 'Покажи свої руки й папір'),
          custom: false,
          categories: [],
        ),
      );
      await tester.pumpWidget(
        servicesApp(
          services,
          fakeGroupLive(services),
          Builder(
            builder: (context) => TextButton(
              onPressed: () => showDaySheet(context, groupId: 'g1', day: day),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      final sheet = tester.getRect(find.byType(BottomSheet));
      expect(sheet.height, lessThan(900 * 0.5));
      expect(
        sheet.bottom -
            tester.getBottomLeft(find.byKey(const Key('submit-photo'))).dy,
        lessThan(120),
        reason: 'no empty space under the button',
      );
    });
  });
}
