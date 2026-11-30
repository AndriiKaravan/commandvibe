import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/design_gallery.dart';
import '../../support/test_fonts.dart';

/// Golden images of the whole system, drawn with the real Roboto from the Flutter SDK.
///
/// They were made on macOS and are compared only there, and only when the SDK fonts are found: another
/// platform rasterises text differently, which would fail without any regression. To renew them after a
/// deliberate change of the design, run `flutter test --update-goldens test/core/design` on macOS.
void main() {
  group('design gallery', skip: !Platform.isMacOS, () {
    var fontsLoaded = false;

    setUpAll(() async {
      fontsLoaded = await loadTestFonts();
    });

    for (final (name, size) in [
      ('desktop', const Size(1440, 1500)),
      ('tablet', const Size(1024, 1500)),
      ('mobile', const Size(390, 2100)),
    ]) {
      for (final brightness in Brightness.values) {
        testWidgets('should look the same on $name in ${brightness.name}', (
          tester,
        ) async {
          if (!fontsLoaded) {
            // Without the SDK fonts the images would be blocks; do not compare them.
            markTestSkipped('SDK fonts not found');
            return;
          }
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);

          await tester.pumpWidget(DesignGallery.app(brightness: brightness));
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('goldens/gallery_${name}_${brightness.name}.png'),
          );
        });
      }
    }
  });
}
