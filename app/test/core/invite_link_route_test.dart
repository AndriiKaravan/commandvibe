import 'package:commandvibe/core/router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

const _token = 'abcDEF_123-xyz7890ABCD';

Future<GoRouter> _open(WidgetTester tester) async {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (context, state) => const Text('welcome')),
      inviteLinkRoute(),
      GoRoute(
        path: '/join',
        builder: (context, state) =>
            Text('join ${state.uri.queryParameters['t']}'),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(MaterialApp.router(routerConfig: router));
  return router;
}

void main() {
  group('inviteLinkRoute', () {
    testWidgets(
      'should open the join page when an invite link reaches the running app',
      (tester) async {
        final router = await _open(tester);

        router.go('/j/$_token');
        await tester.pumpAndSettle();

        expect(find.text('join $_token'), findsOneWidget);
      },
    );

    testWidgets('should do the same for the full link the system hands over', (
      tester,
    ) async {
      final router = await _open(tester);

      router.go('https://commandvibe.karavanstudio.dev/j/$_token');
      await tester.pumpAndSettle();

      expect(find.text('join $_token'), findsOneWidget);
    });
  });
}
