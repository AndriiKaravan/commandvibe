import 'package:commandvibe/core/design/app_chip.dart';
import 'package:commandvibe/features/feed/data/feed_models.dart';
import 'package:commandvibe/features/feed/ui/feed_filters_bar.dart';
import 'package:commandvibe/features/groups/data/groups_repository.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FeedFiltersBar', () {
    Future<List<FeedFilter>> pump(
      WidgetTester tester,
      FeedFilter filter, {
      List<GroupMember> members = const [],
    }) async {
      final changes = <FeedFilter>[];
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('uk'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: FeedFiltersBar(
              filter: filter,
              days: const [0, 1],
              members: members,
              onChanged: changes.add,
            ),
          ),
        ),
      );
      return changes;
    }

    testWidgets(
      'should mark "All" while nothing narrows the feed and clear the rest',
      (tester) async {
        var changes = await pump(tester, const FeedFilter());
        expect(
          tester.widget<AppChip>(find.byKey(const Key('filter-all'))).selected,
          isTrue,
        );

        await tester.pumpWidget(const SizedBox());
        changes = await pump(
          tester,
          const FeedFilter(day: 1, mine: true, popular: true),
        );
        expect(
          tester.widget<AppChip>(find.byKey(const Key('filter-all'))).selected,
          isFalse,
        );

        await tester.tap(find.byKey(const Key('filter-all')));

        expect(changes.single.isEmpty, isTrue);
      },
    );

    testWidgets(
      'should clear only the day when "All" is picked in the day menu',
      (tester) async {
        final changes = await pump(
          tester,
          const FeedFilter(day: 1, mine: true),
        );

        await tester.tap(find.byKey(const Key('filter-day')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Усі').last);
        await tester.pumpAndSettle();

        expect(changes.single.day, isNull);
        expect(changes.single.mine, isTrue);
      },
    );

    testWidgets('should switch to the most liked photos and keep the day', (
      tester,
    ) async {
      final changes = await pump(tester, const FeedFilter(day: 1));

      await tester.tap(find.byKey(const Key('filter-popular')));

      expect(changes.single.popular, isTrue);
      expect(changes.single.day, 1);
    });

    testWidgets('should keep the popular order when another filter changes', (
      tester,
    ) async {
      final changes = await pump(tester, const FeedFilter(popular: true));

      await tester.tap(find.byKey(const Key('filter-mine')));

      expect(changes.single.mine, isTrue);
      expect(changes.single.popular, isTrue);
    });

    const olena = GroupMember(
      id: 'm1',
      displayName: 'Олена',
      status: 'active',
      isOrganizer: false,
    );

    testWidgets('should drop "Mine" when a member is picked', (tester) async {
      final changes = await pump(
        tester,
        const FeedFilter(mine: true),
        members: const [olena],
      );

      await tester.tap(find.byKey(const Key('filter-member')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Олена').last);
      await tester.pumpAndSettle();

      expect(changes.single.memberId, 'm1');
      expect(changes.single.mine, isFalse);
    });

    testWidgets('should drop the member when "Mine" is picked', (tester) async {
      final changes = await pump(
        tester,
        const FeedFilter(memberId: 'm1'),
        members: const [olena],
      );

      await tester.tap(find.byKey(const Key('filter-mine')));

      expect(changes.single.mine, isTrue);
      expect(changes.single.memberId, isNull);
    });

    testWidgets('should keep every filter on a phone screen', (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pump(tester, const FeedFilter(), members: const [olena]);

      for (final key in ['all', 'popular', 'mine', 'day', 'member']) {
        expect(
          tester.getRect(find.byKey(Key('filter-$key'))).right,
          lessThanOrEqualTo(400),
          reason: key,
        );
      }
    });
  });
}
