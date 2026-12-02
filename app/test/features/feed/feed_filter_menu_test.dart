import 'package:commandvibe/features/feed/data/feed_models.dart';
import 'package:commandvibe/features/feed/ui/feed_filter_menu.dart';
import 'package:commandvibe/features/groups/data/groups_repository.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _members = [
  GroupMember(
    id: 'm1',
    displayName: 'Олена',
    status: 'active',
    isOrganizer: false,
  ),
];

Widget _app(Widget child) => MaterialApp(
  locale: const Locale('uk'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(appBar: AppBar(actions: [child])),
);

Future<List<FeedFilter>> _pump(WidgetTester tester) async {
  final changes = <FeedFilter>[];
  await tester.pumpWidget(
    _app(
      FeedFilterMenu(
        filter: const FeedFilter(),
        days: const [0, 1],
        members: _members,
        onChanged: changes.add,
      ),
    ),
  );
  await tester.tap(find.byKey(const Key('feed-filters')));
  await tester.pumpAndSettle();
  return changes;
}

void main() {
  group('FeedFilterMenu', () {
    testWidgets('should narrow the feed to my photos from the title bar', (
      tester,
    ) async {
      final changes = await _pump(tester);

      await tester.tap(find.byKey(const Key('filter-mine')));
      await tester.pumpAndSettle();

      expect(changes, [const FeedFilter(mine: true)]);
    });

    testWidgets('should ask which day, then narrow to it', (tester) async {
      final changes = await _pump(tester);

      await tester.tap(find.byKey(const Key('filter-day')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('День 2'));
      await tester.pumpAndSettle();

      expect(changes, [const FeedFilter(day: 1)]);
    });

    testWidgets('should ask which member, then narrow to them', (tester) async {
      final changes = await _pump(tester);

      await tester.tap(find.byKey(const Key('filter-member')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Олена'));
      await tester.pumpAndSettle();

      expect(changes, [const FeedFilter(memberId: 'm1')]);
    });
  });

  group('ActiveFilterChip', () {
    testWidgets('should name the filter in force and drop it', (tester) async {
      var cleared = 0;
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('uk'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ActiveFilterChip(
              filter: const FeedFilter(memberId: 'm1'),
              members: _members,
              onClear: () => cleared++,
            ),
          ),
        ),
      );

      expect(find.text('Олена'), findsOneWidget);
      tester.widget<InputChip>(find.byType(InputChip)).onDeleted!();

      expect(cleared, 1);
    });

    testWidgets('should take no room while all photos are shown', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('uk'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ActiveFilterChip(
              filter: const FeedFilter(),
              members: _members,
              onClear: () {},
            ),
          ),
        ),
      );

      expect(find.byType(InputChip), findsNothing);
    });
  });
}
