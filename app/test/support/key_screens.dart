import 'package:commandvibe/core/design/app_card.dart';
import 'package:commandvibe/core/design/step_strip.dart';
import 'package:commandvibe/core/design/tab_strip.dart';
import 'package:commandvibe/core/design/tokens.dart';
import 'package:commandvibe/core/theme/app_theme.dart';
import 'package:commandvibe/core/theme/glass_panel.dart';
import 'package:commandvibe/features/calendar/data/calendar_models.dart';
import 'package:commandvibe/features/calendar/ui/days_summary.dart';
import 'package:commandvibe/features/calendar/ui/doors_grid.dart';
import 'package:commandvibe/features/final/data/final_models.dart';
import 'package:commandvibe/features/final/ui/final_body.dart';
import 'package:commandvibe/features/profile/profile_card.dart';
import 'package:commandvibe/features/profile/profile_columns.dart';
import 'package:commandvibe/features/profile/profile_link_row.dart';
import 'package:commandvibe/features/profile/profile_summary.dart';
import 'package:commandvibe/features/progress/data/progress_models.dart';
import 'package:commandvibe/features/santa/data/santa_models.dart';
import 'package:commandvibe/features/santa/ui/santa_summary_card.dart';
import 'package:commandvibe/features/screen/data/screen_models.dart';
import 'package:commandvibe/features/screen/ui/big_screen_view.dart';
import 'package:commandvibe/features/screen/ui/screen_view_model.dart';
import 'package:commandvibe/features/standings/data/standings_models.dart';
import 'package:commandvibe/features/standings/ui/rating_tabs.dart';
import 'package:commandvibe/features/standings/ui/standings_list.dart';
import 'package:commandvibe/features/standings/ui/your_place_card.dart';
import 'package:commandvibe/features/today/ui/mini_calendar_card.dart';
import 'package:commandvibe/features/today/ui/team_rating_card.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// The key screens built from their own widgets with fixed data, for golden images: no services and no
/// network, so the same pixels come out on every run.
final _now = DateTime.utc(2026, 12, 3, 8);

Standings _standings() => Standings(
  items: [
    for (final (i, name) in [
      'Ірина',
      'Тарас',
      'Андрій',
      'Оля',
      'Макс',
      'Даша',
      'Ігор',
    ].indexed)
      StandingItem(
        memberId: 'm$i',
        displayName: name,
        points: 152 - i * 9,
        rank: i + 1,
        mine: i == 2,
        fans: i < 3 ? 3 - i : 0,
      ),
  ],
  me: const MyPlace(rank: 3, points: 134, toNext: 9),
);

GameProgress _progress() => GameProgress(
  currentDay: 2,
  serverTime: _now,
  days: [
    for (var i = 0; i < 7; i++)
      DayProgress(dayIndex: i, done: 4, total: 8, mine: i < 2),
  ],
);

List<CalendarDay> _days() => [
  for (var i = 0; i < 7; i++)
    CalendarDay(
      dayIndex: i,
      date: '2026-12-0${i + 1}',
      opensAt: DateTime.utc(2026, 12, i + 1, 7),
      state: i <= 2 ? DayState.open : DayState.closed,
      revealAt: DateTime.utc(2026, 12, i + 3, 7),
      task: i <= 2
          ? TaskItem(
              title: TaskText(
                uk: [
                  'Найсмішніша чашка',
                  'Листівка команди',
                  'Сніданок разом',
                ][i],
              ),
              description: const TaskText(uk: 'Опис'),
              custom: false,
              categories: const [],
            )
          : null,
    ),
];

Widget _page(List<Widget> children) => SingleChildScrollView(
  padding: const EdgeInsets.all(AppSpacing.md),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.md,
    children: children,
  ),
);

Widget _rating() => _page([
  YourPlaceCard(standings: _standings()),
  RatingTabs(
    leaders: AppCard(
      title: 'Таблиця лідерів',
      child: StandingsList(items: _standings().items, trend: const {'m1': 1}),
    ),
    journal: const SizedBox.shrink(),
  ),
]);

Widget _calendar() => _page([
  const DaysLegend(),
  DoorsGrid(days: _days(), progress: _progress(), now: _now, onOpen: (_) {}),
  const DaysProgressLine(progress: null, points: 134, rank: 3),
]);

Widget _today() => _page([
  TeamRatingCard(standings: _standings(), onOpenRating: () {}),
  MiniCalendarCard(progress: _progress(), onOpenCalendar: () {}),
]);

Widget _panel() => _page([
  const StepStrip(
    steps: [
      StepItem(
        title: '1. Запросіть команду',
        caption: '8 учасників',
        icon: Icons.group_add_outlined,
        state: StepProgress.done,
      ),
      StepItem(
        title: '2. Налаштуйте календар',
        caption: '7 днів',
        icon: Icons.edit_calendar_outlined,
        state: StepProgress.current,
      ),
      StepItem(
        title: '3. Додайте призи',
        caption: 'Ще не додано',
        icon: Icons.emoji_events_outlined,
        state: StepProgress.todo,
      ),
    ],
  ),
  AppTabStrip(
    labels: const [
      'Огляд та запрошення',
      'Налаштування гри',
      'Учасники та посилання',
    ],
    index: 0,
    onChanged: (_) {},
  ),
  SantaSummaryBody(
    state: const SantaState(enabled: true, participants: 5),
    onOpen: () {},
  ),
]);

Widget _profile() => _page([
  ProfileColumns(
    left: [
      ProfileCard(
        summary: const ProfileSummary(
          displayName: 'Андрій',
          avatar: null,
          points: 134,
          rank: 3,
          daysDone: 2,
          daysSoFar: 3,
          fans: 4,
        ),
        onChangeAvatar: () {},
        footer: Column(
          children: [
            ProfileLinkRow(
              icon: Icons.receipt_long,
              label: 'Журнал балів',
              onTap: () {},
            ),
            ProfileLinkRow(
              icon: Icons.help_outline,
              label: 'Як грати',
              onTap: () {},
            ),
          ],
        ),
      ),
      SantaSummaryBody(state: const SantaState(enabled: false), onOpen: () {}),
    ],
    right: const [GlassPanel(child: Text('Сповіщення'))],
  ),
]);

Widget _final() => _page([
  FinalBody(
    data: FinalData.fromJson({
      'top': [
        for (var i = 0; i < 3; i++)
          {
            'displayName': ['Ірина', 'Тарас', 'Андрій'][i],
            'rank': i + 1,
            'points': 152 - i * 9,
          },
      ],
      'nominations': {
        'sympathy': {'displayName': 'Олена', 'fans': 9},
      },
      'prizes': {
        'hidden': false,
        'showNow': true,
        'places': ['Термокружка', 'Настільна гра', 'Набір стікерів'],
      },
    }),
  ),
]);

/// A big-screen body over fixed data, in its own view model.
Widget bigScreen(ScreenViewModel viewModel) => BigScreenBody(
  viewModel: viewModel,
  now: () => DateTime(2026, 12, 3, 10, 30),
);

ScreenData screenData() => ScreenData.fromJson({
  'groupName': 'Відділ продажу',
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
        'title': {'uk': 'Найсмішніша чашка'},
        'description': {'uk': 'Сфотографуй свою чашку на робочому місці'},
        'custom': false,
        'categories': ['office'],
      },
    },
  },
  'progress': {'done': 6, 'total': 8},
  'leaders': [
    for (var i = 0; i < 5; i++)
      {
        'displayName': ['Ірина', 'Тарас', 'Андрій', 'Оля', 'Макс'][i],
        'points': 152 - i * 9,
        'rank': i + 1,
      },
  ],
  'serverTime': _now.toIso8601String(),
});

/// What the golden test draws: a name and the widget.
final Map<String, Widget Function()> keyScreens = {
  'rating': _rating,
  'calendar': _calendar,
  'today_cards': _today,
  'panel': _panel,
  'profile': _profile,
  'final': _final,
};

/// The tests load Roboto, but the theme names no family, so the images would fall back to blocks.
ThemeData _withFont(ThemeData theme) =>
    theme.copyWith(textTheme: theme.textTheme.apply(fontFamily: 'Roboto'));

Widget keyScreenApp(Widget child, Brightness brightness) => MaterialApp(
  debugShowCheckedModeBanner: false,
  locale: const Locale('uk'),
  theme: _withFont(
    brightness == Brightness.dark
        ? AppTheme.dark(blur: false)
        : AppTheme.light(blur: false),
  ),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  // The app paints its background under the pages; here a plain colour stands for it.
  home: Builder(
    builder: (context) => ColoredBox(
      color: context.glass.background,
      child: Scaffold(body: child),
    ),
  ),
);
