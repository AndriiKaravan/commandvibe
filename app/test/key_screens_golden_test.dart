import 'dart:io';

import 'package:commandvibe/features/screen/ui/screen_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_images.dart';
import 'support/key_screens.dart';
import 'support/scenes.dart';
import 'support/test_fonts.dart';

/// The widths the app is designed for: a phone, a tablet, a desktop and a wide desktop.
const sizes = [
  ('mobile', Size(375, 900)),
  ('tablet', Size(1024, 768)),
  ('desktop', Size(1440, 900)),
  ('wide', Size(1920, 1080)),
];

/// Golden images of every screen at four widths, light and dark. Made on macOS and compared only there with the SDK
/// fonts, like the design gallery. The screens come from `test/support/scenes.dart`. Renew after a deliberate
/// change with `flutter test --update-goldens test/key_screens_golden_test.dart` on macOS.
void main() {
  group('screens', skip: !Platform.isMacOS, () {
    var fontsLoaded = false;

    setUpAll(() async {
      fontsLoaded = await loadTestFonts();
      HttpOverrides.global = FakeImageHttpOverrides();
    });

    tearDownAll(() => HttpOverrides.global = null);

    for (final entry in allScenes().entries) {
      for (final (label, size) in sizes) {
        for (final brightness in Brightness.values) {
          testWidgets(
            '${entry.key} should look the same on $label in ${brightness.name}',
            (tester) async {
              if (!fontsLoaded) {
                markTestSkipped('SDK fonts not found');
                return;
              }
              tester.view.physicalSize = size;
              tester.view.devicePixelRatio = 1;
              addTearDown(tester.view.reset);
              final scene = await entry.value();
              if (scene.live case final live?) {
                addTearDown(live.dispose);
              }

              await tester.pumpWidget(
                keyScreenApp(
                  scene.child,
                  brightness,
                  services: scene.services,
                  live: scene.live,
                ),
              );
              // The pictures come through a fake HTTP client; let them arrive and decode before the shot.
              for (var i = 0; i < 40; i++) {
                await tester.runAsync(
                  () => Future<void>.delayed(const Duration(milliseconds: 50)),
                );
                await tester.pumpAndSettle();
                if (i > 0 && imageCache.pendingImageCount == 0) {
                  break;
                }
              }

              expect(tester.takeException(), isNull);
              await expectLater(
                find.byType(MaterialApp),
                matchesGoldenFile(
                  'goldens/screens/${entry.key}_${label}_${brightness.name}.png',
                ),
              );
            },
          );
        }
      }
    }

    for (final brightness in Brightness.values) {
      testWidgets(
        'big screen should look the same on a TV in ${brightness.name}',
        (tester) async {
          if (!fontsLoaded) {
            markTestSkipped('SDK fonts not found');
            return;
          }
          tester.view.physicalSize = const Size(1920, 1080);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          final viewModel = ScreenViewModel(
            load: () async => screenData(),
            clock: () => DateTime.utc(2026, 12, 3, 8),
          );
          addTearDown(viewModel.dispose);
          await viewModel.refresh();

          await tester.pumpWidget(
            keyScreenApp(bigScreen(viewModel), brightness),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile(
              'goldens/screens/big_screen_tv_${brightness.name}.png',
            ),
          );
        },
      );
    }
  });
}
