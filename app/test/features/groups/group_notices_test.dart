import 'package:commandvibe/core/realtime/group_live.dart';
import 'package:commandvibe/features/groups/data/groups_repository.dart';
import 'package:commandvibe/features/groups/ui/group_notices.dart';
import 'package:commandvibe/features/notifications/data/notifications_models.dart';
import 'package:commandvibe/features/progress/data/progress_models.dart';
import 'package:commandvibe/features/standings/data/standings_models.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ks_core/testing.dart';

GroupLive _liveWith(GroupSummary summary) => GroupLive(
  FakeRealtimeClient(),
  groupId: 'g1',
  loadProgress: () async => GameProgress(
    days: const [],
    currentDay: null,
    serverTime: DateTime.utc(2026, 12),
  ),
  loadStandings: () async => const Standings(items: [], me: null),
  loadNotifications: () async => const NotificationsPage(items: [], unread: 0),
  loadGroup: () async => summary,
  onRevoked: () {},
);

void main() {
  group('GroupNotices', () {
    Future<void> pump(WidgetTester tester, GroupLive live) async {
      live.start();
      addTearDown(live.dispose);
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('uk'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: GroupLiveScope(live: live, child: const GroupNotices()),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('should tell every member when the finished game is erased', (
      tester,
    ) async {
      await pump(
        tester,
        _liveWith(
          GroupSummary(
            id: 'g1',
            name: 'Office',
            ownerUid: 'o1',
            autoEraseAt: DateTime.utc(2027, 1, 7, 8),
          ),
        ),
      );

      expect(find.byKey(const Key('group-erase-notice')), findsOneWidget);
      expect(find.textContaining('буде стерто'), findsOneWidget);
    });

    testWidgets('should show nothing while no date is known', (tester) async {
      await pump(
        tester,
        _liveWith(const GroupSummary(id: 'g1', name: 'Office', ownerUid: 'o1')),
      );

      expect(find.byKey(const Key('group-erase-notice')), findsNothing);
      expect(find.byKey(const Key('group-deletion-banner')), findsNothing);
    });
  });
}
