import 'package:commandvibe/features/groups/ui/group_home_view_model.dart';
import 'package:commandvibe/features/groups/ui/organizer_panel_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_app.dart';

/// A group the organizer sees: [members] are the JSONs the server lists, [deletionAt] a requested deletion.
FakeBackend _backend({
  required List<Map<String, Object?>> Function() members,
  String? Function()? deletionAt,
  void Function(String path)? onPost,
}) => FakeBackend({
  'GET /groups/g1': (_) => groupJson(deletionAt: deletionAt?.call()),
  'GET /groups/g1/members': (_) => members(),
  'GET /groups/g1/calendar': (_) => {
    'game': null,
    'days': <Object?>[],
    'serverTime': '2026-12-03T08:00:00.000Z',
  },
  'GET /groups/g1/prizes': (_) => {'places': <Object?>[]},
  'GET /groups/g1/santa': (_) => {'enabled': false},
  'POST /groups/g1/members/p1/approve': (request) {
    onPost?.call(request.url.path);
    return null;
  },
});

Future<void> _pump(
  WidgetTester tester,
  FakeBackend backend, {
  Size size = const Size(1440, 1600),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final services = await fakeServices(backend, organizer: true);
  final live = fakeGroupLive(services, isOwner: true);
  addTearDown(live.dispose);
  await tester.pumpWidget(
    servicesApp(services, live, const OrganizerPanelView(groupId: 'g1')),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('OrganizerPanelView', () {
    testWidgets(
      'should use the group read for the whole shell and leave it alive',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 1600);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final backend = _backend(
          members: () => [memberJson('o', 'Андрій', organizer: true)],
        );
        final services = await fakeServices(backend, organizer: true);
        final home = GroupHomeViewModel(
          services.groups,
          services.realtime,
          groupId: 'g1',
          isOwner: true,
        );
        final live = fakeGroupLive(services, isOwner: true, home: home);
        addTearDown(live.dispose);
        // The shell reads it when it starts.
        await tester.runAsync(home.reload);
        await tester.pumpWidget(
          servicesApp(services, live, const OrganizerPanelView(groupId: 'g1')),
        );
        await tester.pumpAndSettle();
        expect(home.groupName, 'Відділ продажу');
        expect(
          backend.calls.where((c) => c == 'GET /groups/g1/members').length,
          1,
        );

        // The panel goes away; the shell's model must still work for the next tab.
        await tester.pumpWidget(servicesApp(services, live, const SizedBox()));
        await tester.runAsync(home.reload);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('should open on the tab a link names and follow a new one', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1440, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final services = await fakeServices(
        _backend(members: () => [memberJson('o', 'Андрій', organizer: true)]),
        organizer: true,
      );
      final live = fakeGroupLive(services, isOwner: true);
      addTearDown(live.dispose);
      Widget panel(int tab) => servicesApp(
        services,
        live,
        OrganizerPanelView(groupId: 'g1', initialTab: tab),
      );

      await tester.pumpWidget(panel(2));
      await tester.pumpAndSettle();
      expect(find.text('Персональні посилання'), findsWidgets);

      await tester.pumpWidget(panel(4));
      await tester.pumpAndSettle();
      expect(find.text('Скарги та модерація'), findsOneWidget);
    });

    testWidgets(
      'should move to the named tab again when the same link comes anew',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 1600);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final services = await fakeServices(
          _backend(members: () => [memberJson('o', 'Андрій', organizer: true)]),
          organizer: true,
        );
        final live = fakeGroupLive(services, isOwner: true);
        addTearDown(live.dispose);
        Widget panel(int key) => servicesApp(
          services,
          live,
          OrganizerPanelView(groupId: 'g1', initialTab: 2, linkKey: key),
        );

        await tester.pumpWidget(panel(1));
        await tester.pumpAndSettle();
        // The organizer goes to the settings by hand...
        await tester.tap(find.text('Налаштування гри'));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('danger-zone')), findsOneWidget);

        // ...and the same push arrives once more.
        await tester.pumpWidget(panel(2));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('danger-zone')), findsNothing);
        expect(find.text('Персональні посилання'), findsWidgets);
      },
    );

    testWidgets('should show the setup steps with what is still to do', (
      tester,
    ) async {
      await _pump(
        tester,
        _backend(members: () => [memberJson('o', 'Андрій', organizer: true)]),
      );

      expect(find.text('1. Запросіть команду'), findsOneWidget);
      expect(find.text('2. Налаштуйте календар'), findsOneWidget);
      expect(find.text('3. Додайте призи'), findsOneWidget);
      expect(find.text('Ще не налаштовано'), findsOneWidget);
    });

    testWidgets(
      'should list a waiting player on the overview and update after approval',
      (tester) async {
        var approved = false;
        await _pump(
          tester,
          _backend(
            members: () => [
              memberJson('o', 'Андрій', organizer: true),
              memberJson('p1', 'Марта', pending: !approved),
            ],
            onPost: (_) => approved = true,
          ),
        );

        expect(find.text('Чекають підтвердження'), findsOneWidget);
        expect(find.text('Марта'), findsOneWidget);

        await tester.tap(find.text('Підтвердити'));
        await tester.pumpAndSettle();

        expect(find.text('Чекають підтвердження'), findsNothing);
        expect(find.text('Марта'), findsOneWidget);
      },
    );

    testWidgets(
      'should offer the danger zone only while no deletion is asked',
      (tester) async {
        await _pump(
          tester,
          _backend(members: () => [memberJson('o', 'Андрій', organizer: true)]),
        );
        await tester.tap(find.text('Налаштування гри'));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('danger-zone')), findsOneWidget);
      },
    );

    testWidgets(
      'should hide the danger zone when a deletion is already asked',
      (tester) async {
        await _pump(
          tester,
          _backend(
            members: () => [memberJson('o', 'Андрій', organizer: true)],
            deletionAt: () => '2026-12-05T08:00:00.000Z',
          ),
        );
        await tester.tap(find.text('Налаштування гри'));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('danger-zone')), findsNothing);
      },
    );

    testWidgets('should ask to type the group name before a deletion', (
      tester,
    ) async {
      await _pump(
        tester,
        _backend(members: () => [memberJson('o', 'Андрій', organizer: true)]),
      );
      await tester.tap(find.text('Налаштування гри'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('delete-group')));
      await tester.tap(find.byKey(const Key('delete-group')));
      await tester.pumpAndSettle();

      expect(find.text('Видалити групу?'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
    });
  });
}
