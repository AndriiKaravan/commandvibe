import 'package:commandvibe/core/router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  group('formerTodayRoute', () {
    testWidgets('should send an old link to the Today tab to the calendar', (
      tester,
    ) async {
      final router = GoRouter(
        initialLocation: '/g/g1/today',
        routes: [
          GoRoute(
            path: '/g/:groupId/days',
            builder: (context, state) =>
                Text('calendar of ${state.pathParameters['groupId']}'),
          ),
          GoRoute(
            path: '/g/:groupId',
            builder: (context, state) => const Text('group'),
            routes: [formerTodayRoute()],
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();

      expect(find.text('calendar of g1'), findsOneWidget);
    });
  });
}
