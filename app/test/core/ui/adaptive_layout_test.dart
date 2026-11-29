import 'package:commandvibe/core/ui/adaptive_shell.dart';
import 'package:commandvibe/core/ui/tab_page.dart';
import 'package:commandvibe/core/ui/window_size.dart';
import 'package:commandvibe/features/feed/ui/feed_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _tabs = [
  ShellTab(label: 'Сьогодні', icon: Icons.today),
  ShellTab(label: 'Календар', icon: Icons.calendar_month),
  ShellTab(label: 'Стрічка', icon: Icons.photo_library),
  ShellTab(label: 'Рейтинг', icon: Icons.emoji_events),
  ShellTab(label: 'Група', icon: Icons.groups),
];

List<Widget> _cards(String prefix) => [
  for (var i = 0; i < 12; i++)
    Card(
      key: Key('$prefix-$i'),
      child: SizedBox(height: 120, child: Text('$prefix $i ${'текст ' * 20}')),
    ),
];

Future<void> _pump(
  WidgetTester tester,
  Size size, {
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: AdaptiveShell(
        currentIndex: 0,
        onSelected: (_) {},
        tabs: _tabs,
        child: TabPage(
          title: 'Сьогодні',
          secondary: _cards('side'),
          children: _cards('main'),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('WindowSize', () {
    test('should follow the Material 3 width classes at 600 and 1024', () {
      expect(WindowSize.forWidth(599), WindowSize.compact);
      expect(WindowSize.forWidth(600), WindowSize.medium);
      expect(WindowSize.forWidth(1023), WindowSize.medium);
      expect(WindowSize.forWidth(1024), WindowSize.expanded);
    });
  });

  group('feedColumnsFor', () {
    test('should show one column up to a tablet, then two, then three', () {
      expect(feedColumnsFor(390), 1);
      expect(feedColumnsFor(1000), 1);
      expect(feedColumnsFor(1024), 2);
      expect(feedColumnsFor(1440), 3);
    });
  });

  group('AdaptiveShell with a TabPage', () {
    for (final size in const [
      Size(390, 844),
      Size(600, 900),
      Size(1024, 768),
      Size(1194, 834),
      Size(1440, 900),
      Size(1920, 1080),
    ]) {
      testWidgets('should lay out at ${size.width.toInt()} without overflow', (
        tester,
      ) async {
        await _pump(tester, size);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('should fit a phone on its side at 200% text', (tester) async {
      await _pump(tester, const Size(844, 390), textScale: 2);
      expect(tester.takeException(), isNull);
    });

    testWidgets('should keep the bottom bar and one column on a phone', (
      tester,
    ) async {
      await _pump(tester, const Size(390, 844));

      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byType(NavigationRail), findsNothing);
      expect(find.byKey(const Key('tab-secondary-pane')), findsNothing);
    });

    testWidgets('should use a rail and one capped column on a tablet', (
      tester,
    ) async {
      await _pump(tester, const Size(800, 1100));

      final rail = tester.widget<NavigationRail>(find.byType(NavigationRail));
      expect(rail.extended, isFalse);
      expect(find.byKey(const Key('tab-secondary-pane')), findsNothing);
      expect(
        tester.getSize(find.byKey(const Key('tab-primary-pane'))).width,
        lessThanOrEqualTo(720),
      );
    });

    testWidgets('should show the labelled rail and two panes on a desktop', (
      tester,
    ) async {
      await _pump(tester, const Size(1440, 900));

      final rail = tester.widget<NavigationRail>(find.byType(NavigationRail));
      expect(rail.extended, isTrue);
      expect(find.byKey(const Key('tab-secondary-pane')), findsOneWidget);
      final left = tester.getRect(find.byKey(const Key('main-0')));
      final right = tester.getRect(find.byKey(const Key('side-0')));
      expect(right.left, greaterThan(left.right));
    });
  });
}
