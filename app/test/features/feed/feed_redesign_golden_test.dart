import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_images.dart';
import '../../support/key_screens.dart';
import '../../support/scenes.dart';
import '../../support/test_fonts.dart';

/// The feed and the photo page on a small and a large phone, with the blurred title bar over scrolled content.
void main() {
  group('feed redesign', skip: !Platform.isMacOS, () {
    var fontsLoaded = false;

    setUpAll(() async {
      fontsLoaded = await loadTestFonts();
      HttpOverrides.global = FakeImageHttpOverrides();
    });

    tearDownAll(() => HttpOverrides.global = null);

    Future<void> shoot(
      WidgetTester tester, {
      required Future<Scene> Function() build,
      required Size size,
      required Brightness brightness,
      required String name,
      double scrollBy = 0,
    }) async {
      if (!fontsLoaded) {
        markTestSkipped('SDK fonts not found');
        return;
      }
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final scene = await build();
      if (scene.live case final live?) {
        addTearDown(live.dispose);
      }
      await tester.pumpWidget(
        keyScreenApp(
          scene.child,
          brightness,
          services: scene.services,
          live: scene.live,
          blur: true,
        ),
      );
      Future<void> settle() async {
        for (var i = 0; i < 40; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)),
          );
          await tester.pumpAndSettle();
          if (i > 2 && imageCache.pendingImageCount == 0) {
            break;
          }
        }
      }

      await settle();
      if (scrollBy > 0) {
        await tester.drag(find.byType(ListView).first, Offset(0, -scrollBy));
        await settle();
      }
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile(
          '../../goldens/${name}_${size.width.toInt()}_'
          '${brightness.name}.png',
        ),
      );
    }

    for (final size in const [Size(375, 812), Size(430, 932)]) {
      for (final brightness in Brightness.values) {
        final label = '${size.width.toInt()} wide in ${brightness.name}';
        testWidgets('should show the feed under the bar, $label', (tester) {
          return shoot(
            tester,
            build: feedScene,
            size: size,
            brightness: brightness,
            name: 'feed_scrolled',
            scrollBy: 260,
          );
        });
        testWidgets('should show the photo page, $label', (tester) {
          return shoot(
            tester,
            build: photoPageScene,
            size: size,
            brightness: brightness,
            name: 'photo_page',
          );
        });
      }
    }
  });
}
