import 'package:commandvibe/core/design/tokens.dart';
import 'package:commandvibe/core/theme/app_theme.dart';
import 'package:commandvibe/core/ui/adaptive_shell.dart';
import 'package:commandvibe/core/ui/shell_rail.dart';
import 'package:commandvibe/core/ui/shell_top_bar.dart';
import 'package:commandvibe/core/ui/tab_page.dart';
import 'package:commandvibe/core/ui/window_size.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _tabs = [
  ShellTab(label: 'Сьогодні', icon: Icons.today),
  ShellTab(label: 'Календар', icon: Icons.calendar_month),
  ShellTab(label: 'Стрічка', icon: Icons.photo_library),
  ShellTab(label: 'Рейтинг', icon: Icons.emoji_events),
  ShellTab(label: 'Я', icon: Icons.person, wideLabel: 'Мій профіль'),
];

Future<void> _pump(
  WidgetTester tester, {
  required Size size,
  int index = 0,
  ValueChanged<int>? onSelected,
  Set<int> badges = const {},
  Widget? topBar,
  Widget? railHeader,
  Widget? railFooter,
  Widget child = const Text('body'),
  Brightness brightness = Brightness.light,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('uk'),
      theme: brightness == Brightness.light
          ? AppTheme.light(blur: false)
          : AppTheme.dark(blur: false),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: AdaptiveShell(
        currentIndex: index,
        onSelected: onSelected ?? (_) {},
        tabs: _tabs,
        badges: badges,
        topBar: topBar,
        railHeader: railHeader,
        railFooter: railFooter,
        child: child,
      ),
    ),
  );
}

void main() {
  group('window size classes', () {
    test('should follow the design breakpoints, 768 and 1280', () {
      expect(WindowSize.forWidth(767), WindowSize.compact);
      expect(WindowSize.forWidth(768), WindowSize.medium);
      expect(WindowSize.forWidth(1279), WindowSize.medium);
      expect(WindowSize.forWidth(1280), WindowSize.expanded);
    });
  });

  group('AdaptiveShell', () {
    testWidgets('should be a bottom bar of five tabs on a phone', (
      tester,
    ) async {
      await _pump(tester, size: const Size(375, 800));

      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byType(ShellRail), findsNothing);
      for (final tab in _tabs) {
        expect(find.text(tab.label), findsOneWidget);
      }
    });

    testWidgets('should keep a phone in landscape on the bottom bar', (
      tester,
    ) async {
      await _pump(tester, size: const Size(700, 360));

      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byType(ShellRail), findsNothing);
    });

    testWidgets('should be a narrow icon rail on a tablet', (tester) async {
      await _pump(tester, size: const Size(1024, 768));

      expect(find.byType(NavigationBar), findsNothing);
      expect(
        tester.getSize(find.byType(ShellRail)).width,
        AppSizes.railCompact,
      );
      // Labels live in tooltips, not on screen.
      expect(find.text('Календар'), findsNothing);
      expect(find.byTooltip('Календар'), findsOneWidget);
      expect(find.byTooltip('Мій профіль'), findsOneWidget);
    });

    testWidgets('should be a labelled 240 px rail on a desktop', (
      tester,
    ) async {
      await _pump(tester, size: const Size(1440, 900));

      expect(tester.getSize(find.byType(ShellRail)).width, AppSizes.railWide);
      for (final tab in _tabs) {
        expect(find.text(tab.wideLabel ?? tab.label), findsOneWidget);
      }
      // The long label replaces the short one, it does not join it.
      expect(find.text('Я'), findsNothing);
    });

    testWidgets('should mark the chosen tab and report a tapped one', (
      tester,
    ) async {
      int? picked;
      await _pump(
        tester,
        size: const Size(1440, 900),
        index: 2,
        onSelected: (index) => picked = index,
      );

      final selected = tester.widget<Semantics>(
        find.ancestor(
          of: find.text('Стрічка'),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is Semantics && widget.properties.selected == true,
          ),
        ),
      );
      expect(selected.properties.selected, isTrue);

      await tester.tap(find.text('Рейтинг'));
      expect(picked, 3);
    });

    testWidgets('should be activated by a screen reader, not only by a tap', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      int? picked;
      await _pump(
        tester,
        size: const Size(1440, 900),
        onSelected: (index) => picked = index,
      );

      tester.semantics.tap(find.semantics.byLabel('Рейтинг'));

      expect(picked, 3);
      semantics.dispose();
    });

    testWidgets('should read a tab of the icon rail once', (tester) async {
      final semantics = tester.ensureSemantics();
      await _pump(tester, size: const Size(1024, 768));

      expect(find.bySemanticsLabel('Календар'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('should keep the top bar below the status bar of a tablet', (
      tester,
    ) async {
      tester.view.padding = const FakeViewPadding(top: 24);
      tester.view.viewPadding = const FakeViewPadding(top: 24);
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewPadding);
      await _pump(
        tester,
        size: const Size(1024, 768),
        topBar: const ShellTopBar(title: 'Відділ продажу'),
      );

      expect(tester.getRect(find.byType(ShellTopBar)).top, 24);
      expect(tester.takeException(), isNull);
    });

    testWidgets('should show a dot on a tab with news', (tester) async {
      await _pump(tester, size: const Size(1440, 900), badges: const {1});

      expect(
        tester
            .widgetList<Badge>(find.byType(Badge))
            .where((b) => b.isLabelVisible),
        hasLength(1),
      );
    });

    testWidgets('should put the top bar over the content from a tablet up', (
      tester,
    ) async {
      for (final size in const [Size(1024, 768), Size(1440, 900)]) {
        await _pump(
          tester,
          size: size,
          topBar: const SizedBox(
            key: Key('top-bar'),
            width: double.infinity,
            height: AppSizes.topBar,
          ),
        );

        final bar = tester.getRect(find.byKey(const Key('top-bar')));
        final body = tester.getRect(find.text('body'));
        expect(bar.bottom, lessThanOrEqualTo(body.top));
        expect(bar.left, tester.getRect(find.byType(ShellRail)).right);
      }
    });

    testWidgets('should not draw the top bar on a phone', (tester) async {
      await _pump(
        tester,
        size: const Size(375, 800),
        topBar: const SizedBox(
          key: Key('top-bar'),
          width: double.infinity,
          height: AppSizes.topBar,
        ),
      );

      expect(find.byKey(const Key('top-bar')), findsNothing);
    });

    testWidgets('should show the header and footer of the rail on a desktop', (
      tester,
    ) async {
      await _pump(
        tester,
        size: const Size(1440, 900),
        railHeader: const Text('шапка'),
        railFooter: const Text('низ'),
      );

      expect(find.text('шапка'), findsOneWidget);
      expect(find.text('низ'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    for (final size in const [
      Size(375, 800),
      Size(1024, 768),
      Size(1440, 900),
      Size(1920, 1080),
    ]) {
      for (final brightness in Brightness.values) {
        testWidgets(
          'should lay out at ${size.width.toInt()} in ${brightness.name} without overflow',
          (tester) async {
            await _pump(
              tester,
              size: size,
              brightness: brightness,
              topBar: const ShellTopBar(title: 'Відділ продажу'),
            );

            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  });

  group('TabPage inside the shell', () {
    testWidgets('should keep its own title bar on a phone', (tester) async {
      await _pump(
        tester,
        size: const Size(375, 800),
        child: const TabPage(title: 'Рейтинг', children: [Text('зміст')]),
      );

      expect(find.byType(AppBar), findsOneWidget);
    });

    testWidgets(
      'should hand the title bar to the shell and keep a heading on a desktop',
      (tester) async {
        await _pump(
          tester,
          size: const Size(1440, 900),
          topBar: const ShellTopBar(title: 'Відділ продажу'),
          child: const TabPage(title: 'Рейтинг', children: [Text('зміст')]),
        );

        expect(find.byType(AppBar), findsNothing);
        expect(find.text('Рейтинг'), findsWidgets);
        expect(find.text('зміст'), findsOneWidget);
      },
    );
  });

  group('ShellTopBar', () {
    testWidgets('should show the title, the note under it and the actions', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(blur: false),
          home: Scaffold(
            body: ShellTopBar(
              title: 'Відділ продажу',
              subtitle: 'День 5 з 14',
              actions: [
                IconButton(onPressed: () {}, icon: const Icon(Icons.add)),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Відділ продажу'), findsOneWidget);
      expect(find.text('День 5 з 14'), findsOneWidget);
      expect(find.byIcon(Icons.add), findsOneWidget);
      expect(tester.getSize(find.byType(ShellTopBar)).height, AppSizes.topBar);
    });
  });
}
