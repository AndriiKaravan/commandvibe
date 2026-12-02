import 'package:commandvibe/features/join/ui/organizer_invite.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<List<String>> _pump(WidgetTester tester, {bool own = false}) async {
  final done = <String>[];
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('uk'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: OrganizerInviteBody(
          groupName: 'Review',
          ownsGroup: own,
          onOpenGroups: () => done.add('groups'),
          onJoinAsPlayer: () async => done.add('join as player'),
        ),
      ),
    ),
  );
  return done;
}

void main() {
  group('OrganizerInviteBody', () {
    testWidgets('should name the group and offer both ways', (tester) async {
      final done = await _pump(tester);

      expect(find.textContaining('Review'), findsOneWidget);
      await tester.tap(find.byKey(const Key('organizer-to-groups')));

      expect(done, ['groups']);
    });

    testWidgets('should sign out to join only after a confirmation', (
      tester,
    ) async {
      final done = await _pump(tester);

      await tester.tap(find.byKey(const Key('organizer-join-as-player')));
      await tester.pumpAndSettle();
      expect(done, isEmpty);

      await tester.tap(find.widgetWithText(FilledButton, 'Вийти'));
      await tester.pumpAndSettle();

      expect(done, ['join as player']);
    });

    testWidgets('should lead the owner to this very group', (tester) async {
      await _pump(tester, own: true);

      expect(find.text('До групи'), findsOneWidget);
    });
  });
}
