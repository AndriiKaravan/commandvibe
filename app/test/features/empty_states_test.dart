import 'package:commandvibe/features/calendar/ui/days_view.dart';
import 'package:commandvibe/features/feed/ui/feed_empty_state.dart';
import 'package:commandvibe/features/notifications/ui/notifications_view.dart';
import 'package:commandvibe/features/standings/ui/standings_list.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget child) => MaterialApp(
  locale: const Locale('uk'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: child),
);

void main() {
  group('FeedEmptyState', () {
    testWidgets('should say when photos appear and lead to today', (
      tester,
    ) async {
      var opened = false;
      await tester.pumpWidget(
        _app(
          FeedEmptyState(
            filtered: false,
            onClearFilter: () {},
            onOpenToday: () => opened = true,
          ),
        ),
      );
      expect(find.text('Поки немає фото'), findsOneWidget);
      expect(find.textContaining('9:00'), findsOneWidget);
      await tester.tap(find.text('До завдання дня'));
      expect(opened, isTrue);
    });

    testWidgets('should offer to clear a filter that hides everything', (
      tester,
    ) async {
      var cleared = false;
      await tester.pumpWidget(
        _app(
          FeedEmptyState(
            filtered: true,
            onClearFilter: () => cleared = true,
            onOpenToday: () {},
          ),
        ),
      );
      expect(find.text('Нічого за цим фільтром'), findsOneWidget);
      await tester.tap(find.text('Скинути фільтр'));
      expect(cleared, isTrue);
    });
  });

  group('StandingsList', () {
    testWidgets('should explain how points come before the first day', (
      tester,
    ) async {
      var helped = false;
      await tester.pumpWidget(
        _app(
          StandingsList(
            items: const [],
            trend: const {},
            onOpenHelp: () => helped = true,
          ),
        ),
      );
      expect(find.text('Поки немає балів'), findsOneWidget);
      expect(find.textContaining('першого дня'), findsOneWidget);
      await tester.tap(find.text('Як нараховуються бали'));
      expect(helped, isTrue);
    });
  });

  group('NotificationsList', () {
    testWidgets('should say what will land here', (tester) async {
      await tester.pumpWidget(
        _app(NotificationsList(items: const [], onOpen: (_) {})),
      );
      expect(find.text('Поки що тихо'), findsOneWidget);
      expect(find.textContaining('лайки'), findsOneWidget);
    });
  });

  group('DaysNoGame', () {
    testWidgets('should lead the organizer to the game setup', (tester) async {
      var setup = false;
      await tester.pumpWidget(
        _app(DaysNoGame(isOwner: true, onSetup: () => setup = true)),
      );
      await tester.tap(find.text('Налаштувати гру'));
      expect(setup, isTrue);
    });

    testWidgets('should tell a player the organizer is still preparing', (
      tester,
    ) async {
      await tester.pumpWidget(_app(DaysNoGame(isOwner: false, onSetup: () {})));
      expect(find.text('Налаштувати гру'), findsNothing);
      expect(find.textContaining('організатор'), findsOneWidget);
    });
  });
}
