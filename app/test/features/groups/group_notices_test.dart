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

import '../../support/fake_app.dart';

GroupLive _liveWith(GroupSummary summary, {bool isOwner = false}) => GroupLive(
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
  isOwner: isOwner,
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

    GroupSummary lost() => GroupSummary(
      id: 'g1',
      name: 'Office',
      ownerUid: 'o1',
      telegramLostAt: DateTime.utc(2026, 12, 3, 10),
    );

    testWidgets('should tell the organizer the chat was unlinked', (
      tester,
    ) async {
      await pump(tester, _liveWith(lost(), isOwner: true));

      expect(find.byKey(const Key('telegram-lost-notice')), findsOneWidget);
    });

    testWidgets('should not bother members about the chat', (tester) async {
      await pump(tester, _liveWith(lost()));

      expect(find.byKey(const Key('telegram-lost-notice')), findsNothing);
    });

    GroupSummary webhookLost() => GroupSummary(
      id: 'g1',
      name: 'Office',
      ownerUid: 'o1',
      chatWebhookLostAt: DateTime.utc(2026, 12, 3, 10),
    );

    testWidgets(
      'should tell the organizer the Slack or Teams news was turned off',
      (tester) async {
        await pump(tester, _liveWith(webhookLost(), isOwner: true));

        expect(find.byKey(const Key('webhook-lost-notice')), findsOneWidget);
        expect(find.text('Налаштувати знову'), findsOneWidget);
      },
    );

    testWidgets('should not bother members about the webhook', (tester) async {
      await pump(tester, _liveWith(webhookLost()));

      expect(find.byKey(const Key('webhook-lost-notice')), findsNothing);
    });

    test('should read when the webhook was turned off', () async {
      final services = await fakeServices(
        FakeBackend({
          'GET /groups/g1': (_) => {
            'id': 'g1',
            'name': 'Office',
            'ownerUid': 'o1',
            'chatWebhookLostAt': '2026-12-03T10:00:00.000Z',
          },
        }),
      );
      final summary = await services.groups.group('g1');
      expect(summary.chatWebhookLostAt, DateTime.utc(2026, 12, 3, 10));
    });

    testWidgets('should not call a never-started draft a finished game', (
      tester,
    ) async {
      await pump(
        tester,
        _liveWith(
          GroupSummary(
            id: 'g1',
            name: 'Office',
            ownerUid: 'o1',
            isDraft: true,
            autoEraseAt: DateTime.utc(2027, 1, 7, 8),
          ),
        ),
      );

      expect(find.textContaining('так і не почалася'), findsOneWidget);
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
