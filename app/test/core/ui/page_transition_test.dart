import 'dart:ui' as ui;

import 'package:commandvibe/core/theme/app_theme.dart';
import 'package:commandvibe/core/theme/glass_panel.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

const _marker = Color(0xFFFF0000);

/// The colour of one pixel of what is on screen.
Future<Color> _pixel(WidgetTester tester, Offset at) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(const Key('screen')),
  );
  late ByteData bytes;
  late int width;
  await tester.runAsync(() async {
    final image = await boundary.toImage();
    width = image.width;
    bytes = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
  });
  final index = (at.dy.toInt() * width + at.dx.toInt()) * 4;
  return Color.fromARGB(
    255,
    bytes.getUint8(index),
    bytes.getUint8(index + 1),
    bytes.getUint8(index + 2),
  );
}

Future<void> _pumpHalfWay(
  WidgetTester tester, {
  required Brightness brightness,
}) async {
  tester.view.physicalSize = const Size(400, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final navigator = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    RepaintBoundary(
      key: const Key('screen'),
      child: MaterialApp(
        navigatorKey: navigator,
        theme: brightness == Brightness.dark
            ? AppTheme.dark(blur: false)
            : AppTheme.light(blur: false),
        builder: (context, child) => GlassBackground(child: child!),
        // The first page is all red: any of it showing through the next page is the fault.
        home: const Scaffold(
          body: ColoredBox(
            key: Key('old-page'),
            color: _marker,
            child: SizedBox.expand(),
          ),
        ),
      ),
    ),
  );
  navigator.currentState!.push(
    MaterialPageRoute<void>(
      builder: (_) => const Scaffold(body: SizedBox.expand()),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 250));
}

void main() {
  group('page transition', () {
    for (final brightness in Brightness.values) {
      testWidgets(
        'should never show the page underneath through the one sliding in, ${brightness.name}',
        (tester) async {
          debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
          await _pumpHalfWay(tester, brightness: brightness);

          // Just inside the incoming page, where the page underneath has not moved away yet.
          final incoming = tester.getRect(find.byType(Scaffold).last);
          final old = tester.getRect(
            find.byKey(const Key('old-page'), skipOffstage: false),
          );
          expect(
            incoming.left,
            lessThan(old.right),
            reason: 'the pages overlap',
          );
          await expectLater(
            find.byKey(const Key('screen')),
            matchesGoldenFile(
              '../../goldens/page_transition_${brightness.name}.png',
            ),
          );
          final seen = await _pixel(tester, Offset(incoming.left + 4, 400));
          debugDefaultTargetPlatformOverride = null;

          expect(
            (seen.r > 0.8 && seen.g < 0.3 && seen.b < 0.3),
            isFalse,
            reason: 'the red page underneath shows through: $seen',
          );
        },
      );
    }
  });
}
