import 'package:commandvibe/core/router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

/// A tab that remembers the group it was built for, as every real tab does through its view model.
class _Tab extends StatefulWidget {
  const _Tab({required this.groupId});

  final String groupId;

  @override
  State<_Tab> createState() => _TabState();
}

class _TabState extends State<_Tab> {
  static int created = 0;
  late final String builtFor = widget.groupId;

  @override
  void initState() {
    super.initState();
    created++;
  }

  @override
  Widget build(BuildContext context) => Text('tab of $builtFor');
}

void main() {
  group('groupTab', () {
    setUp(() => _TabState.created = 0);

    GoRouter router() => GoRouter(
      initialLocation: '/g/a/today',
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, shell) => Scaffold(body: shell),
          branches: [
            groupTab(
              'today',
              (_) async => null,
              (state) => _Tab(groupId: state.pathParameters['groupId']!),
            ),
            groupTab(
              'feed',
              (_) async => null,
              (state) => _Tab(groupId: state.pathParameters['groupId']!),
            ),
          ],
        ),
      ],
    );

    testWidgets(
      'should not show the old group in a tab after a push opens another group',
      (tester) async {
        final goRouter = router();
        await tester.pumpWidget(MaterialApp.router(routerConfig: goRouter));
        await tester.pumpAndSettle();
        expect(find.text('tab of a'), findsOneWidget);

        goRouter.go('/g/b/today');
        await tester.pumpAndSettle();

        expect(find.text('tab of a'), findsNothing);
        expect(find.text('tab of b'), findsOneWidget);
      },
    );

    testWidgets('should keep the state of a tab while the group stays the same', (
      tester,
    ) async {
      final goRouter = router();
      await tester.pumpWidget(MaterialApp.router(routerConfig: goRouter));
      await tester.pumpAndSettle();

      goRouter.go('/g/a/feed');
      await tester.pumpAndSettle();
      goRouter.go('/g/a/today');
      await tester.pumpAndSettle();

      // One state for today and one for feed: switching tabs does not rebuild them.
      expect(_TabState.created, 2);
    });
  });
}
