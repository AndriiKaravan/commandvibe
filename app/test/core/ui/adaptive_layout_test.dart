import 'package:commandvibe/core/design/tokens.dart';
import 'package:commandvibe/core/ui/adaptive_shell.dart';
import 'package:commandvibe/core/ui/shell_rail.dart';
import 'package:commandvibe/core/ui/tab_page.dart';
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
  int primaryFlex = 3,
  int secondaryFlex = 2,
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
          primaryFlex: primaryFlex,
          secondaryFlex: secondaryFlex,
          secondary: _cards('side'),
          children: _cards('main'),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('feedColumnsFor', () {
    test(
      'should grow from one column on a phone to four on a large desktop',
      () {
        expect(feedColumnsFor(390), 1);
        expect(feedColumnsFor(639), 1);
        expect(feedColumnsFor(696), 2);
        expect(feedColumnsFor(952), 2);
        expect(feedColumnsFor(1200), 3);
        expect(feedColumnsFor(1680), 4);
      },
    );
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
      expect(find.byType(ShellRail), findsNothing);
      expect(find.byKey(const Key('tab-secondary-pane')), findsNothing);
    });

    testWidgets('should use a rail and one capped column on a tablet', (
      tester,
    ) async {
      await _pump(tester, const Size(800, 1100));

      expect(
        tester.getSize(find.byType(ShellRail)).width,
        AppSizes.railCompact,
      );
      expect(find.byKey(const Key('tab-secondary-pane')), findsNothing);
      expect(
        tester.getSize(find.byKey(const Key('tab-primary-pane'))).width,
        lessThanOrEqualTo(720),
      );
    });

    testWidgets('should give a page a 65 to 35 split when it asks for it', (
      tester,
    ) async {
      await _pump(
        tester,
        const Size(1440, 900),
        primaryFlex: 13,
        secondaryFlex: 7,
      );

      final main = tester.getSize(find.byKey(const Key('tab-primary-pane')));
      final side = tester.getSize(find.byKey(const Key('tab-secondary-pane')));
      expect(main.width / (main.width + side.width), closeTo(0.65, 0.01));
    });

    testWidgets('should show the labelled rail and two panes on a desktop', (
      tester,
    ) async {
      await _pump(tester, const Size(1440, 900));

      expect(tester.getSize(find.byType(ShellRail)).width, AppSizes.railWide);
      expect(find.byKey(const Key('tab-secondary-pane')), findsOneWidget);
      final left = tester.getRect(find.byKey(const Key('main-0')));
      final right = tester.getRect(find.byKey(const Key('side-0')));
      expect(right.left, greaterThan(left.right));
    });
  });
}
