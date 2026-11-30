import 'dart:io';

import 'package:commandvibe/features/screen/ui/screen_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/key_screens.dart';
import 'support/test_fonts.dart';

/// Golden images of the key screens at phone and desktop width, light and dark. Made on macOS and compared only
/// there with the SDK fonts, like the design gallery. Renew after a deliberate change with
/// `flutter test --update-goldens test/key_screens_golden_test.dart` on macOS.
void main() {
  group('key screens', skip: !Platform.isMacOS, () {
    var fontsLoaded = false;

    setUpAll(() async {
      fontsLoaded = await loadTestFonts();
    });

    for (final entry in keyScreens.entries) {
      for (final (label, size) in [
        ('mobile', const Size(375, 900)),
        ('desktop', const Size(1440, 900)),
      ]) {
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

              await tester.pumpWidget(keyScreenApp(entry.value(), brightness));
              await tester.pumpAndSettle();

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
