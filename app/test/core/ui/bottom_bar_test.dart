import 'dart:io';

import 'package:commandvibe/core/theme/app_theme.dart';
import 'package:commandvibe/core/theme/glass_panel.dart';
import 'package:commandvibe/core/ui/adaptive_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

// The organizer's six tabs: the widest set a phone shows.
const _tabs = [
  ShellTab(label: 'Сьогодні', icon: Icons.today),
  ShellTab(label: 'Календар', icon: Icons.calendar_month),
  ShellTab(label: 'Стрічка', icon: Icons.photo_library),
  ShellTab(label: 'Рейтинг', icon: Icons.emoji_events),
  ShellTab(label: 'Я', icon: Icons.person),
  ShellTab(label: 'Панель', icon: Icons.tune),
];

/// The tests load Roboto, but the theme names no family: without it every glyph is a wide block.
ThemeData _withRoboto(ThemeData theme) {
  final labels = theme.navigationBarTheme.labelTextStyle!;
  return theme.copyWith(
    textTheme: theme.textTheme.apply(fontFamily: 'Roboto'),
    navigationBarTheme: theme.navigationBarTheme.copyWith(
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => labels.resolve(states)?.copyWith(fontFamily: 'Roboto'),
      ),
    ),
  );
}

Future<void> _pump(
  WidgetTester tester, {
  required double width,
  required Brightness brightness,
  double textScale = 1,
}) async {
  tester.view.physicalSize = Size(width, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: _withRoboto(
        brightness == Brightness.dark
            ? AppTheme.dark(blur: false)
            : AppTheme.light(blur: false),
      ),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: GlassBackground(child: child!),
      ),
      home: AdaptiveShell(
        currentIndex: 0,
        onSelected: (_) {},
        tabs: _tabs,
        child: const SizedBox.expand(),
      ),
    ),
  );
}

Future<void> _loadRoboto() async {
  final loader = FontLoader('Roboto');
  for (final file in ['Regular', 'Bold']) {
    final bytes = File('assets/fonts/Roboto-$file.ttf').readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

void main() {
  setUpAll(_loadRoboto);

  group('bottom bar of six tabs', () {
    for (final width in [375.0, 430.0]) {
      for (final brightness in Brightness.values) {
        for (final scale in [1.0, 1.3]) {
          testWidgets(
            'should keep every label on one line at $width pt, ${brightness.name}, text x$scale',
            (tester) async {
              await _pump(
                tester,
                width: width,
                brightness: brightness,
                textScale: scale,
              );

              final heights = {
                for (final tab in _tabs)
                  tab.label: tester.getSize(find.text(tab.label)).height,
              };
              final oneLine = heights['Я']!;
              for (final entry in heights.entries) {
                expect(
                  entry.value,
                  oneLine,
                  reason: '${entry.key} wraps into several lines',
                );
              }
              final tops = {
                for (final tab in _tabs)
                  tester.getTopLeft(find.text(tab.label)).dy,
              };
              expect(
                tops,
                hasLength(1),
                reason: 'labels sit on different rows',
              );
            },
          );
        }
      }
    }

    testWidgets('should look the same on a small and a large phone', (
      tester,
    ) async {
      await _pump(tester, width: 375, brightness: Brightness.light);
      await expectLater(
        find.byType(NavigationBar),
        matchesGoldenFile('../../goldens/bottom_bar_375_light.png'),
      );
      await _pump(tester, width: 430, brightness: Brightness.dark);
      await expectLater(
        find.byType(NavigationBar),
        matchesGoldenFile('../../goldens/bottom_bar_430_dark.png'),
      );
    });
  });

  group('status bar style', () {
    test(
      'should show dark icons on a light page and light icons on a dark one',
      () {
        final light = statusBarStyleFor(Brightness.light);
        final dark = statusBarStyleFor(Brightness.dark);

        expect(light.statusBarIconBrightness, Brightness.dark);
        expect(light.statusBarBrightness, Brightness.light);
        expect(dark.statusBarIconBrightness, Brightness.light);
        expect(dark.statusBarBrightness, Brightness.dark);
      },
    );

    testWidgets('should be announced by the page background of each theme', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(blur: false),
          home: const GlassBackground(child: SizedBox.expand()),
        ),
      );

      // The app and each page paint the backdrop; the outermost one is the app's.
      final region = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
        find
            .descendant(
              of: find.byType(GlassBackground).first,
              matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
            )
            .first,
      );

      expect(region.value.statusBarIconBrightness, Brightness.dark);
    });
  });
}
