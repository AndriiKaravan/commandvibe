import 'package:commandvibe/core/realtime/group_live.dart';
import 'package:commandvibe/features/feed/ui/feed_view.dart';
import 'package:commandvibe/features/notifications/data/notifications_models.dart';
import 'package:commandvibe/features/progress/data/progress_models.dart';
import 'package:commandvibe/features/standings/data/standings_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ks_core/ks_core.dart';
import 'package:ks_core/testing.dart';

import '../../support/fake_app.dart';

Map<String, Object?> _item(int index, {int likes = 0, bool mine = false}) => {
  'memberId': 'm$index',
  'displayName': 'Учасник $index',
  'likes': {'count': likes, 'mine': likes > 0, 'canLike': !mine},
  'commentCount': 0,
  'submittedAt': '2026-12-02T${(20 - index).toString().padLeft(2, '0')}:00:00Z',
  'access': 'full',
  'photoUrl': '/photos/g1/1/m$index.jpg',
  'blurUrl': '/photos/g1/1/m$index.blur.jpg',
  'width': 1200,
  'height': 900,
  'mine': mine,
  'dayIndex': 1,
  'taskTitle': {'uk': 'Завдання'},
  'revealAt': '2026-12-02T18:00:00.000Z',
};

void main() {
  group('FeedView', () {
    testWidgets('should keep the scroll position when a like refreshes it', (
      tester,
    ) async {
      var likes = 1;
      final backend = FakeBackend({
        'GET /groups/g1/feed': (_) => {
          'items': [
            for (var i = 0; i < 12; i++) _item(i, likes: i == 8 ? likes : 0),
          ],
        },
        'GET /groups/g1/members': (_) => [],
      });
      final services = await fakeServices(backend);
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        servicesApp(
          services,
          fakeGroupLive(services),
          const FeedView(groupId: 'g1'),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      final list = find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.drag(list, const Offset(0, -1800));
      await tester.pump();
      final before = tester.state<ScrollableState>(list).position.pixels;
      expect(before, greaterThan(500));

      likes = 0;
      (services.realtime as FakeRealtimeClient).emit(
        RealtimeEvent(
          topic: 'group:g1',
          type: 'like.changed',
          data: const {},
          id: 'e1',
          serverTime: DateTime.utc(2026, 12),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));

      expect(tester.state<ScrollableState>(list).position.pixels, before);
    });

    testWidgets('should keep the scroll position after I take my like back', (
      tester,
    ) async {
      var liked = true;
      final backend = FakeBackend({
        'GET /groups/g1/feed': (_) => {
          'items': [
            for (var i = 0; i < 12; i++) _item(i, likes: liked ? 1 : 0),
          ],
        },
        for (var i = 0; i < 12; i++)
          'DELETE /groups/g1/days/1/submissions/m$i/like': (_) {
            liked = false;
            return null;
          },
      });
      final services = await fakeServices(backend);
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        servicesApp(
          services,
          fakeGroupLive(services),
          const FeedView(groupId: 'g1'),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      final list = find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.drag(list, const Offset(0, -2600));
      await tester.pump();
      final before = tester.state<ScrollableState>(list).position.pixels;

      await tester.tap(find.byKey(const Key('like-button')).first);
      await tester.pump(const Duration(milliseconds: 100));
      (services.realtime as FakeRealtimeClient).emit(
        RealtimeEvent(
          topic: 'group:g1',
          type: 'like.changed',
          data: const {},
          id: 'e2',
          serverTime: DateTime.utc(2026, 12),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));

      expect(tester.state<ScrollableState>(list).position.pixels, before);
    });

    testWidgets('should show my photos as a grid of three thumbnails a row', (
      tester,
    ) async {
      final backend = FakeBackend({
        'GET /groups/g1/feed': (_) => {
          'items': [for (var i = 0; i < 7; i++) _item(i, mine: true)],
        },
      });
      final services = await fakeServices(backend);
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        servicesApp(
          services,
          fakeGroupLive(services),
          const FeedView(groupId: 'g1'),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byKey(const Key('feed-grid')), findsNothing);

      await tester.tap(find.byKey(const Key('feed-filters')));
      // The first frame only starts the menu animation; the second one finishes it.
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.byKey(const Key('filter-mine')));
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 300));
      }

      expect(find.byKey(const Key('feed-grid')), findsOneWidget);
      final tiles = find.byKey(const Key('feed-grid-tile'));
      expect(tiles, findsNWidgets(7));
      final firstRow = tester.getTopLeft(tiles.at(0)).dy;
      expect(tester.getTopLeft(tiles.at(2)).dy, firstRow);
      expect(tester.getTopLeft(tiles.at(3)).dy, greaterThan(firstRow));
    });

    testWidgets(
      'should keep the waiting tasks under the bar, hide them going down and bring them back going up',
      (tester) async {
        final backend = FakeBackend({
          'GET /groups/g1/feed': (_) => {
            'items': [for (var i = 0; i < 12; i++) _item(i)],
          },
          'GET /groups/g1/calendar': (_) => {
            'game': null,
            'days': [
              {
                'dayIndex': 0,
                'date': '2026-12-01',
                'opensAt': '2026-12-01T07:00:00.000Z',
                'state': 'open',
                'task': {
                  'title': {'uk': 'Сніговик'},
                  'description': {'uk': 'Зліпи'},
                },
              },
            ],
            'serverTime': '2026-12-01T08:00:00.000Z',
          },
        });
        final services = await fakeServices(backend);
        final live = fakeGroupLive(
          services,
          progress: GameProgress(
            days: const [
              DayProgress(dayIndex: 0, done: 1, total: 3, mine: false),
            ],
            currentDay: 0,
            serverTime: DateTime.utc(2026, 12, 1, 8),
          ),
        )..start();
        addTearDown(live.dispose);
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 2;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          servicesApp(services, live, const FeedView(groupId: 'g1')),
        );
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(milliseconds: 100));

        final card = find.byKey(const Key('todo-0'));
        final rest = tester.getTopLeft(card).dy;
        expect(rest, lessThan(tester.getTopLeft(find.text('Учасник 0')).dy));

        final list = find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first;
        await tester.drag(list, const Offset(0, -600));
        await tester.pump();
        expect(
          tester
              .hitTestOnBinding(tester.getCenter(card))
              .path
              .any((entry) => entry.target == tester.renderObject(card)),
          isFalse,
          reason: 'the strip slid away',
        );

        await tester.drag(list, const Offset(0, 200));
        await tester.pump();
        expect(tester.getTopLeft(card).dy, rest, reason: 'it came back');
        expect(
          tester.getTopLeft(list).dy,
          lessThan(rest),
          reason: 'the feed still scrolls under it',
        );
      },
    );

    testWidgets(
      'should keep the photos in place when the last waiting task is done while scrolled',
      (tester) async {
        final backend = FakeBackend({
          'GET /groups/g1/feed': (_) => {
            'items': [for (var i = 0; i < 12; i++) _item(i)],
          },
          'GET /groups/g1/calendar': (_) => {
            'game': null,
            'days': [
              {
                'dayIndex': 0,
                'date': '2026-12-01',
                'opensAt': '2026-12-01T07:00:00.000Z',
                'state': 'open',
                'task': {
                  'title': {'uk': 'Сніговик'},
                  'description': {'uk': 'Зліпи'},
                },
              },
            ],
            'serverTime': '2026-12-01T08:00:00.000Z',
          },
        });
        final services = await fakeServices(backend);
        var done = false;
        final live = GroupLive(
          services.realtime,
          groupId: 'g1',
          loadProgress: () async => GameProgress(
            days: [DayProgress(dayIndex: 0, done: 1, total: 3, mine: done)],
            currentDay: 0,
            serverTime: DateTime.utc(2026, 12, 1, 8),
          ),
          loadStandings: () async => const Standings(items: [], me: null),
          loadNotifications: () async =>
              const NotificationsPage(items: [], unread: 0),
          loadGroup: () => services.groups.group('g1'),
          onRevoked: () {},
          isOwner: false,
        )..start();
        addTearDown(live.dispose);
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 2;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          servicesApp(services, live, const FeedView(groupId: 'g1')),
        );
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.byKey(const Key('todo-0')), findsOneWidget);

        final list = find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first;
        await tester.drag(list, const Offset(0, -900));
        await tester.pump();
        final photo = find.text('Учасник 3');
        final before = tester.getTopLeft(photo).dy;

        done = true;
        await live.progress.reload();
        await tester.pump();
        await tester.pump();

        expect(find.byKey(const Key('todo-0')), findsNothing);
        expect(tester.getTopLeft(photo).dy, before);
      },
    );
  });
}
