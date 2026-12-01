import 'package:commandvibe/core/locale/app_language.dart';
import 'package:commandvibe/core/realtime/group_live.dart';
import 'package:commandvibe/core/theme/app_theme.dart';
import 'package:commandvibe/core/theme/app_theme_mode.dart';
import 'package:commandvibe/features/groups/data/groups_repository.dart';
import 'package:commandvibe/features/notifications/data/notifications_models.dart';
import 'package:commandvibe/features/progress/data/progress_models.dart';
import 'package:commandvibe/features/shell/group_chrome.dart';
import 'package:commandvibe/features/standings/data/standings_models.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ks_core/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

GroupLive _live({bool playing = true, int unread = 3}) {
  final live = GroupLive(
    FakeRealtimeClient(),
    groupId: 'g1',
    loadProgress: () async => GameProgress(
      days: [
        for (var i = 0; i < 14; i++)
          DayProgress(dayIndex: i, done: 0, total: 12, mine: null),
      ],
      currentDay: 4,
      serverTime: DateTime.utc(2026, 12, 5),
    ),
    loadStandings: () async => Standings(
      items: [
        const StandingItem(
          memberId: 'm1',
          displayName: 'Ірина',
          points: 152,
          rank: 1,
          mine: false,
        ),
        StandingItem(
          memberId: 'm2',
          displayName: 'Андрій',
          points: 128,
          rank: 2,
          mine: playing,
        ),
      ],
      me: playing ? const MyPlace(rank: 2, points: 128) : null,
    ),
    loadNotifications: () async =>
        NotificationsPage(items: const [], unread: unread),
    loadGroup: () async =>
        const GroupSummary(id: 'g1', name: 'Відділ продажу', ownerUid: 'o1'),
    onRevoked: () {},
    isOwner: true,
  )..start();
  addTearDown(live.dispose);
  return live;
}

Future<void> _pump(
  WidgetTester tester,
  Widget Function(GroupLive live) build, {
  GroupLive? live,
  Size size = const Size(1440, 900),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final group = live ?? _live();
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('uk'),
      theme: AppTheme.light(blur: false),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: GroupLiveScope(
        live: group,
        child: Scaffold(body: build(group)),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('GroupTopBar', () {
    testWidgets('should name the group, the day and the unread bell', (
      tester,
    ) async {
      await _pump(
        tester,
        (live) => GroupTopBar(live: live, isOwner: false, onManage: () {}),
      );

      expect(find.text('Відділ продажу'), findsOneWidget);
      expect(find.text('День 5 з 14'), findsOneWidget);
      expect(find.byIcon(Icons.notifications_outlined), findsWidgets);
    });

    testWidgets('should offer group management to the organizer only', (
      tester,
    ) async {
      var managed = 0;
      await _pump(
        tester,
        (live) =>
            GroupTopBar(live: live, isOwner: true, onManage: () => managed++),
      );

      await tester.tap(find.text('Керування групою'));
      expect(managed, 1);

      await _pump(
        tester,
        (live) => GroupTopBar(live: live, isOwner: false, onManage: () {}),
      );
      expect(find.text('Керування групою'), findsNothing);
    });

    testWidgets('should let the person switch the language from the bar', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final language = AppLanguage.load(await SharedPreferences.getInstance());
      await _pump(
        tester,
        (live) => GroupTopBar(
          live: live,
          isOwner: false,
          onManage: () {},
          language: language,
        ),
      );

      await tester.tap(find.byKey(const Key('top-bar-language')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('English').last);
      await tester.pumpAndSettle();

      expect(language.choice, LanguageChoice.english);
    });

    testWidgets('should fit a tablet without overflow', (tester) async {
      await _pump(
        tester,
        (live) => GroupTopBar(live: live, isOwner: true, onManage: () {}),
        size: const Size(800, 900),
      );

      expect(tester.takeException(), isNull);
    });
  });

  group('GroupRailHeader', () {
    testWidgets('should show the brand with its name on a desktop', (
      tester,
    ) async {
      await _pump(
        tester,
        (live) => GroupRailHeader(
          extended: true,
          live: live,
          loadOwnedGroups: null,
          onOpenGroup: (_) {},
        ),
      );

      expect(find.text('CommandVibe'), findsOneWidget);
    });

    testWidgets(
      'should draw the approved Glass icon as the mark, not a stock icon',
      (tester) async {
        await _pump(
          tester,
          (live) => GroupRailHeader(
            extended: true,
            live: live,
            loadOwnedGroups: null,
            onOpenGroup: (_) {},
          ),
        );

        final mark = tester.widget<Image>(find.byKey(const Key('brand-mark')));
        expect(
          (mark.image as AssetImage).assetName,
          'assets/brand/glass_mark.png',
        );
        expect(find.byIcon(Icons.auto_awesome), findsNothing);
      },
    );

    testWidgets('should keep only the mark of the brand on a tablet', (
      tester,
    ) async {
      await _pump(
        tester,
        (live) => GroupRailHeader(
          extended: false,
          live: live,
          loadOwnedGroups: null,
          onOpenGroup: (_) {},
        ),
        size: const Size(1024, 768),
      );

      expect(find.text('CommandVibe'), findsNothing);
      expect(find.byKey(const Key('brand-mark')), findsOneWidget);
    });

    testWidgets(
      'should let an organizer with several groups switch between them',
      (tester) async {
        String? opened;
        await _pump(
          tester,
          (live) => GroupRailHeader(
            extended: true,
            live: live,
            loadOwnedGroups: () async => const [
              OwnedGroup(
                id: 'g1',
                name: 'Відділ продажу',
                status: 'active',
                activeMembers: 12,
              ),
              OwnedGroup(
                id: 'g2',
                name: 'Підтримка',
                status: 'active',
                activeMembers: 5,
              ),
            ],
            onOpenGroup: (id) => opened = id,
          ),
        );

        await tester.tap(find.byKey(const Key('group-switcher')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Підтримка'));
        await tester.pumpAndSettle();

        expect(opened, 'g2');
      },
    );

    testWidgets('should not show a switcher with one group, or for a member', (
      tester,
    ) async {
      await _pump(
        tester,
        (live) => GroupRailHeader(
          extended: true,
          live: live,
          loadOwnedGroups: () async => const [
            OwnedGroup(
              id: 'g1',
              name: 'Відділ продажу',
              status: 'active',
              activeMembers: 12,
            ),
          ],
          onOpenGroup: (_) {},
        ),
      );
      expect(find.byKey(const Key('group-switcher')), findsNothing);

      await _pump(
        tester,
        (live) => GroupRailHeader(
          extended: true,
          live: live,
          loadOwnedGroups: null,
          onOpenGroup: (_) {},
        ),
      );
      expect(find.byKey(const Key('group-switcher')), findsNothing);
    });
  });

  group('GroupRailFooter', () {
    testWidgets('should show who is looking and in which role', (tester) async {
      await _pump(
        tester,
        (live) => GroupRailFooter(extended: true, live: live, isOwner: true),
      );

      expect(find.text('Андрій'), findsOneWidget);
      expect(find.text('Організатор'), findsOneWidget);
    });

    testWidgets('should name the group for an organizer who does not play', (
      tester,
    ) async {
      await _pump(
        tester,
        (live) => GroupRailFooter(extended: true, live: live, isOwner: true),
        live: _live(playing: false),
      );

      expect(find.text('Організатор'), findsOneWidget);
      expect(find.text('Відділ продажу'), findsOneWidget);
      expect(find.text('Андрій'), findsNothing);
    });

    testWidgets(
      'should keep the theme button a full touch target in the narrow rail',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final mode = AppThemeMode.load(await SharedPreferences.getInstance());
        await _pump(
          tester,
          (live) => SizedBox(
            width: 72,
            child: GroupRailFooter(
              extended: false,
              live: live,
              isOwner: false,
              themeMode: mode,
            ),
          ),
          size: const Size(1024, 768),
        );

        final size = tester.getSize(find.byKey(const Key('theme-menu')));
        expect(size.width, greaterThanOrEqualTo(48));
        expect(size.height, greaterThanOrEqualTo(48));
      },
    );

    testWidgets('should be only the avatar on a tablet', (tester) async {
      await _pump(
        tester,
        (live) => GroupRailFooter(extended: false, live: live, isOwner: false),
        size: const Size(1024, 768),
      );

      expect(find.text('Андрій'), findsNothing);
      expect(find.text('Учасник'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}
