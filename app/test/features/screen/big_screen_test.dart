import 'package:commandvibe/features/screen/data/screen_models.dart';
import 'package:commandvibe/features/screen/ui/big_screen_view.dart';
import 'package:commandvibe/features/screen/ui/screen_view_model.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

final _now = DateTime.utc(2026, 12, 3, 8);

ScreenData _data() => ScreenData.fromJson({
  'groupName': 'Офіс Київ',
  'today': {
    'status': 'active',
    'serverTime': _now.toIso8601String(),
    'day': {
      'dayIndex': 2,
      'date': '2026-12-03',
      'opensAt': '2026-12-03T07:00:00.000Z',
      'state': 'open',
      'task': {
        'id': 't',
        'title': {'uk': 'До і після'},
        'description': {'uk': 'Робоче місце до і після прибирання'},
        'custom': false,
        'categories': ['office'],
      },
    },
  },
  'progress': {'done': 4, 'total': 9},
  'leaders': [
    {'displayName': 'Олена', 'points': 30, 'rank': 1},
    {'displayName': 'Ігор Довгопрізвищенко-Іваненко', 'points': 25, 'rank': 2},
  ],
  'serverTime': _now.toIso8601String(),
});

void main() {
  group('BigScreenBody', () {
    for (final size in const [
      Size(390, 844),
      Size(1024, 768),
      Size(1280, 720),
      Size(1920, 1080),
    ]) {
      testWidgets(
        'should fill a ${size.width.toInt()} screen without overflow',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          final viewModel = ScreenViewModel(
            load: () async => _data(),
            clock: () => _now,
          );
          addTearDown(viewModel.dispose);
          await viewModel.refresh();

          await tester.pumpWidget(
            MaterialApp(
              locale: const Locale('uk'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(body: BigScreenBody(viewModel: viewModel)),
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(find.text('Офіс Київ'), findsOneWidget);
          expect(find.text('До і після'), findsOneWidget);
          expect(find.text('Олена'), findsOneWidget);
        },
      );
    }

    testWidgets(
      'should show only the five leaders, so the room can read them',
      (tester) async {
        tester.view.physicalSize = const Size(1920, 1080);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final many = ScreenData.fromJson({
          'groupName': 'Офіс',
          'today': {'status': 'active', 'serverTime': _now.toIso8601String()},
          'progress': {'done': 4, 'total': 9},
          'leaders': [
            for (var i = 1; i <= 8; i++)
              {'displayName': 'Гравець $i', 'points': 100 - i, 'rank': i},
          ],
          'serverTime': _now.toIso8601String(),
        });
        final viewModel = ScreenViewModel(
          load: () async => many,
          clock: () => _now,
        );
        addTearDown(viewModel.dispose);
        await viewModel.refresh();

        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('uk'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: BigScreenBody(viewModel: viewModel)),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Гравець 5'), findsOneWidget);
        expect(find.text('Гравець 6'), findsNothing);
      },
    );

    testWidgets(
      'should keep the reader\'s own text size on top of the room scale',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final viewModel = ScreenViewModel(
          load: () async => _data(),
          clock: () => _now,
        );
        addTearDown(viewModel.dispose);
        await viewModel.refresh();

        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('uk'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: MediaQuery(
              data: const MediaQueryData(
                size: Size(390, 844),
                textScaler: TextScaler.linear(2),
              ),
              child: Scaffold(body: BigScreenBody(viewModel: viewModel)),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final context = tester.element(find.text('Офіс Київ'));
        expect(MediaQuery.textScalerOf(context).scale(10), 20);
      },
    );
  });
}
