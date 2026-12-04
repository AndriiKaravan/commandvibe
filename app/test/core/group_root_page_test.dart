import 'package:commandvibe/core/router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  group('GroupRootPage', () {
    GoRouter routerAt(String location) => GoRouter(
      initialLocation: location,
      routes: [
        GoRoute(
          path: '/g/:groupId/feed',
          builder: (context, state) =>
              Text('feed of ${state.pathParameters['groupId']}'),
        ),
        GoRoute(
          path: '/g/:groupId',
          redirect: (context, state) =>
              state.uri.path == '/g/${state.pathParameters['groupId']}'
              ? '/g/${state.pathParameters['groupId']}/feed'
              : null,
          builder: (context, state) =>
              GroupRootPage(groupId: state.pathParameters['groupId']!),
          routes: [
            GoRoute(
              path: 'complaints',
              builder: (context, state) =>
                  Scaffold(appBar: AppBar(title: const Text('complaints'))),
            ),
          ],
        ),
      ],
    );

    testWidgets(
      'should lead back to the group, not to an empty page, from a sub-page opened by address',
      (tester) async {
        final router = routerAt('/g/g1/complaints');
        addTearDown(router.dispose);
        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pumpAndSettle();
        expect(find.text('complaints'), findsOneWidget);

        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();

        expect(find.text('feed of g1'), findsOneWidget);
      },
    );
  });
}
