import 'package:commandvibe/core/tab_links.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  group('openGroupLink', () {
    GoRouter build() => GoRouter(
      initialLocation: '/g/g1/feed',
      routes: [
        GoRoute(
          path: '/g/:groupId/feed',
          builder: (context, state) => const Scaffold(body: Text('feed')),
        ),
        GoRoute(
          path: '/g/:groupId',
          builder: (context, state) => const SizedBox.shrink(),
          routes: [
            for (final name in ['notifications', 'complaints'])
              GoRoute(
                path: name,
                builder: (context, state) =>
                    Scaffold(appBar: AppBar(title: Text(name))),
              ),
          ],
        ),
      ],
    );

    testWidgets('should keep the bell list under a sub-page it opens', (
      tester,
    ) async {
      final router = build();
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      router.push('/g/g1/notifications');
      await tester.pumpAndSettle();

      openGroupLink(router, '/g/g1/complaints');
      await tester.pumpAndSettle();
      expect(find.text('complaints'), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      expect(find.text('notifications'), findsOneWidget);
    });

    testWidgets('should switch to a tab rather than stack it', (tester) async {
      final router = build();
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      router.push('/g/g1/notifications');
      await tester.pumpAndSettle();

      openGroupLink(router, '/g/g1/feed');
      await tester.pumpAndSettle();

      expect(find.text('feed'), findsOneWidget);
      expect(router.canPop(), isFalse);
    });
  });
}
