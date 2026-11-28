import 'package:commandvibe/features/feed/data/feed_models.dart';
import 'package:commandvibe/features/feed/ui/feed_filters_bar.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FeedFiltersBar', () {
    Future<List<FeedFilter>> pump(
      WidgetTester tester,
      FeedFilter filter,
    ) async {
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
              members: const [],
              onChanged: changes.add,
            ),
          ),
        ),
      );
      return changes;
    }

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
  });
}
