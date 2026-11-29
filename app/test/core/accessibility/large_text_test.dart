import 'package:commandvibe/core/ui/confirm_dialog.dart';
import 'package:commandvibe/features/calendar/ui/custom_task_sheet.dart';
import 'package:commandvibe/features/final/data/final_models.dart';
import 'package:commandvibe/features/final/ui/final_body.dart';
import 'package:commandvibe/features/final/ui/report_body.dart';
import 'package:commandvibe/features/prizes/data/prizes_models.dart';
import 'package:commandvibe/features/prizes/ui/prizes_card.dart';
import 'package:commandvibe/features/progress/data/progress_models.dart';
import 'package:commandvibe/features/progress/ui/day_progress_card.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// A narrow phone with the system text size at 200%.
Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  bool scroll = true,
}) async {
  tester.view.physicalSize = const Size(360, 780);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('uk'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, app) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: const TextScaler.linear(2)),
        child: app!,
      ),
      home: Scaffold(
        body: scroll ? SingleChildScrollView(child: child) : child,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('Text at 200% on a 360 px phone', () {
    testWidgets('should fit the day progress with the nudge', (tester) async {
      await _pump(
        tester,
        DayProgressCard(
          day: const DayProgress(dayIndex: 0, done: 4, total: 12, mine: true),
          onNudge: () async => 3,
        ),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('should fit the own task form', (tester) async {
      await _pump(tester, const CustomTaskSheet(), scroll: false);
      expect(tester.takeException(), isNull);
    });

    testWidgets('should fit the prizes and the final', (tester) async {
      await _pump(
        tester,
        Column(
          children: [
            const PrizesCard(
              prizes: Prizes(places: ['Сертифікат на вечерю для двох']),
            ),
            FinalBody(
              data: FinalData.fromJson({
                'top': [
                  {
                    'displayName': 'Олександра Довгопрізвищенко',
                    'rank': 1,
                    'points': 120,
                  },
                ],
                'nominations': {
                  'sympathy': {'displayName': 'Олена', 'fans': 9},
                },
                'prizes': {
                  'hidden': false,
                  'showNow': true,
                  'places': ['Кава'],
                },
              }),
            ),
          ],
        ),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('should fit the HR report', (tester) async {
      await _pump(
        tester,
        ReportBody(
          report: HrReport.fromJson({
            'engagement': {
              'joined': 12,
              'active': 11,
              'played': 9,
              'playedShare': 0.82,
            },
            'days': [
              {'dayIndex': 0, 'done': 9, 'total': 11, 'share': 0.82},
            ],
            'tasks': [
              {
                'dayIndex': 0,
                'title': 'Найсмішніші шкарпетки в домі',
                'done': 9,
                'likes': 20,
              },
            ],
          }),
        ),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('should fit a confirmation that asks for a typed word', (
      tester,
    ) async {
      await _pump(
        tester,
        Builder(
          builder: (context) => TextButton(
            onPressed: () => confirmDestructive(
              context,
              title: 'Видалити групу?',
              body: 'Групу буде видалено через 24 години разом з усіма фото.',
              confirmLabel: 'Видалити через 24 години',
              typeToConfirm: 'Офіс Київ',
            ),
            child: const Text('open'),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
