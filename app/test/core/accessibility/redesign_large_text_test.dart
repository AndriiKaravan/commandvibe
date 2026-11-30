import 'package:commandvibe/core/design/step_strip.dart';
import 'package:commandvibe/core/theme/app_theme.dart';
import 'package:commandvibe/core/ui/adaptive_shell.dart';
import 'package:commandvibe/features/calendar/data/calendar_models.dart';
import 'package:commandvibe/features/calendar/ui/days_summary.dart';
import 'package:commandvibe/features/calendar/ui/doors_grid.dart';
import 'package:commandvibe/features/santa/data/santa_models.dart';
import 'package:commandvibe/features/santa/ui/santa_summary_card.dart';
import 'package:commandvibe/features/shell/group_shell.dart';
import 'package:commandvibe/features/standings/data/standings_models.dart';
import 'package:commandvibe/features/standings/ui/standings_list.dart';
import 'package:commandvibe/features/standings/ui/your_place_card.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  Size size = const Size(360, 780),
  String locale = 'uk',
  bool scroll = true,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      locale: Locale(locale),
      theme: AppTheme.dark(blur: false),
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

StandingItem _item(String name, int rank, {bool mine = false}) => StandingItem(
  memberId: name,
  displayName: name,
  points: 1520,
  rank: rank,
  mine: mine,
  fans: 12,
);

void main() {
  group('Redesigned parts at 200% text on 360 px, dark theme', () {
    testWidgets('should fit the place card and the leaderboard', (
      tester,
    ) async {
      await _pump(
        tester,
        Column(
          children: [
            YourPlaceCard(
              standings: Standings(
                items: [_item('Олександра-Марія Вишневецька-Коваленко', 1)],
                me: const MyPlace(rank: 2, points: 1500, toNext: 20),
              ),
            ),
            StandingsList(
              items: [
                _item('Олександра-Марія Вишневецька-Коваленко', 1),
                _item('Тарас', 2, mine: true),
              ],
              trend: const {'Тарас': 12},
            ),
          ],
        ),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('should fit the setup steps and the Santa card', (
      tester,
    ) async {
      await _pump(
        tester,
        Column(
          children: [
            StepStrip(
              steps: [
                for (final state in StepProgress.values)
                  StepItem(
                    title: '2. Налаштуйте календар гри',
                    caption: 'Ще не налаштовано',
                    icon: Icons.edit_calendar,
                    state: state,
                  ),
              ],
            ),
            SantaSummaryBody(
              state: const SantaState(enabled: true, participants: 12),
              onOpen: () {},
            ),
          ],
        ),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('should fit the calendar cards and legend', (tester) async {
      await _pump(
        tester,
        Column(
          children: [
            const DaysLegend(),
            DoorsGrid(
              days: [
                for (var i = 0; i < 5; i++)
                  CalendarDay(
                    dayIndex: i,
                    date: '2026-12-0${i + 1}',
                    opensAt: DateTime.utc(2026, 12, i + 1, 7),
                    state: DayState.open,
                  ),
              ],
              progress: null,
              now: DateTime.utc(2026, 12, 3, 10),
              onOpen: (_) {},
            ),
          ],
        ),
      );
      expect(tester.takeException(), isNull);
    });

    for (final locale in ['uk', 'en']) {
      testWidgets('should fit the six tabs of an organizer ($locale)', (
        tester,
      ) async {
        late List<ShellTab> tabs;
        await _pump(
          tester,
          Builder(
            builder: (context) {
              tabs = groupTabs(AppLocalizations.of(context), isOwner: true);
              return SizedBox(
                height: 700,
                child: AdaptiveShell(
                  currentIndex: 0,
                  onSelected: (_) {},
                  tabs: tabs,
                  child: const SizedBox.expand(),
                ),
              );
            },
          ),
          locale: locale,
        );
        expect(tester.takeException(), isNull);
      });
    }
  });
}
