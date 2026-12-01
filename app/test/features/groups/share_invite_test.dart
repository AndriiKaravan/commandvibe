import 'package:commandvibe/features/groups/ui/create_group_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_app.dart';

void main() {
  group('ShareInvite', () {
    Future<void> pump(
      WidgetTester tester, {
      Future<void> Function()? onReset,
    }) async {
      // The page is long: the QR card, the Telegram card and the buttons need room to be on screen.
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final services = await fakeServices(FakeBackend({}));
      await tester.pumpWidget(
        servicesApp(
          services,
          fakeGroupLive(services),
          ShareInvite(
            inviteUrl: 'https://app.test/j/abcdefghijklmnopqrstuv',
            groupId: 'g1',
            onReset: onReset,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('should offer no reset where the link was just made', (
      tester,
    ) async {
      await pump(tester);

      expect(find.byKey(const Key('invite-reset')), findsNothing);
    });

    testWidgets('should make a new link only after the person confirms', (
      tester,
    ) async {
      var resets = 0;
      await pump(tester, onReset: () async => resets++);

      await tester.tap(find.byKey(const Key('invite-reset')));
      await tester.pumpAndSettle();
      expect(find.text('Скинути посилання?'), findsOneWidget);
      expect(resets, 0);
      await tester.tap(find.byKey(const Key('confirm-destructive')));
      await tester.pumpAndSettle();

      expect(resets, 1);
    });

    testWidgets('should keep the link when the person cancels', (tester) async {
      var resets = 0;
      await pump(tester, onReset: () async => resets++);

      await tester.tap(find.byKey(const Key('invite-reset')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Скасувати'));
      await tester.pumpAndSettle();

      expect(resets, 0);
    });
  });
}
