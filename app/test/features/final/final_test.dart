import 'package:commandvibe/features/final/data/final_models.dart';
import 'package:commandvibe/features/final/ui/final_body.dart';
import 'package:commandvibe/features/final/ui/report_body.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

final _final = FinalData.fromJson({
  'top': [
    {'displayName': 'Олена', 'rank': 1, 'points': 120},
    {'displayName': 'Ігор', 'rank': 2, 'points': 98},
  ],
  'nominations': {
    'fastest': {'displayName': 'Марта', 'firstPlaces': 5},
    'popularPhoto': {'displayName': 'Тарас', 'dayIndex': 3, 'likes': 11},
    'sympathy': {'displayName': 'Олена', 'fans': 9},
  },
  'prizes': {
    'hidden': false,
    'showNow': false,
    'places': ['Сертифікат', 'Кіно'],
    'sympathy': 'Торт',
  },
});

final _report = HrReport.fromJson({
  'engagement': {'joined': 12, 'active': 11, 'played': 9, 'playedShare': 0.82},
  'days': [
    {'dayIndex': 0, 'done': 9, 'total': 11, 'share': 0.82},
    {'dayIndex': 1, 'done': 4, 'total': 11, 'share': 0.36},
  ],
  'tasks': [
    {'dayIndex': 0, 'title': 'Сніговик', 'done': 9, 'likes': 20},
    {'dayIndex': 1, 'title': 'До і після', 'done': 4, 'likes': 3},
  ],
});

Future<void> _pump(WidgetTester tester, Widget body) => tester.pumpWidget(
  MaterialApp(
    locale: const Locale('uk'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: SingleChildScrollView(child: body)),
  ),
);

void main() {
  group('FinalBody', () {
    testWidgets('should show the places with their prizes and the awards', (
      tester,
    ) async {
      await _pump(tester, FinalBody(data: _final));

      expect(find.textContaining('Олена'), findsWidgets);
      expect(find.textContaining('Сертифікат'), findsOneWidget);
      expect(find.textContaining('Марта'), findsOneWidget);
      expect(find.textContaining('Тарас'), findsOneWidget);
      expect(find.textContaining('Торт'), findsOneWidget);
    });
  });

  group('ReportBody', () {
    testWidgets('should show group numbers as shares and the task rating', (
      tester,
    ) async {
      await _pump(tester, ReportBody(report: _report));

      expect(find.textContaining('82%'), findsWidgets);
      expect(find.text('Сніговик'), findsOneWidget);
      expect(find.text('До і після'), findsOneWidget);
    });

    testWidgets(
      'should show the day-to-day change, departments and the previous game',
      (tester) async {
        final report = HrReport.fromJson({
          'engagement': {
            'joined': 12,
            'active': 11,
            'played': 9,
            'playedShare': 0.82,
            'averageShare': 0.59,
          },
          'days': [
            {'dayIndex': 0, 'done': 9, 'total': 11, 'share': 0.82, 'likes': 20},
            {
              'dayIndex': 1,
              'done': 4,
              'total': 11,
              'share': 0.36,
              'likes': 3,
              'change': -0.46,
            },
          ],
          'tasks': <Object>[],
          'departments': {
            'items': [
              {
                'name': 'Продажі',
                'active': 6,
                'played': 5,
                'playedShare': 0.83,
                'averageShare': 0.6,
              },
            ],
            'hidden': 2,
          },
          'previous': {
            'groupName': 'Новий рік',
            'finishedAt': '2026-01-10T07:00:00.000Z',
            'days': 14,
            'active': 10,
            'playedShare': 0.7,
            'averageShare': 0.45,
            'photos': 60,
          },
        });
        expect(report.days[1].change, -0.46);
        expect(report.days[0].change, isNull);
        await _pump(tester, ReportBody(report: report));

        expect(find.textContaining('−46'), findsOneWidget);
        expect(find.textContaining('Продажі'), findsOneWidget);
        expect(find.textContaining('Ще 2'), findsOneWidget);
        expect(find.textContaining('Новий рік'), findsOneWidget);
        expect(find.textContaining('70%'), findsWidgets);
      },
    );
  });
}
