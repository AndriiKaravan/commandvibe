import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/design_gallery.dart';
import '../../support/test_fonts.dart';

/// Golden images of the whole system. They are drawn with the real Roboto from the Flutter SDK and
/// only compared on the platform they were made on, so a font difference elsewhere is not a failure.
void main() {
  group('design gallery', () {
    setUpAll(() async {
      if (!await loadTestFonts()) {
        // Without the SDK fonts the images would be blocks; do not compare them.
        markTestSkipped('SDK fonts not found');
      }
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
