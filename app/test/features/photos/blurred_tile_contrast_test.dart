import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:commandvibe/features/photos/ui/blurred_photo_tile.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_images.dart';

double _contrast(Color a, Color b) {
  final x = a.computeLuminance();
  final y = b.computeLuminance();
  return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
}

void main() {
  group('BlurredPhotoTile over a white photo', () {
    setUp(() => HttpOverrides.global = WhiteImageHttpOverrides());
    tearDown(() => HttpOverrides.global = null);

    for (final size in const [Size(390, 292), Size(170, 210)]) {
      testWidgets(
        'should keep its words and lock readable at ${size.width.toInt()} wide',
        (tester) async {
          final boundary = GlobalKey();
          await tester.pumpWidget(
            MaterialApp(
              locale: const Locale('uk'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              // Material gives the text its usual style; without it the sizes are not the app's.
              home: Material(
                child: Align(
                  alignment: Alignment.topLeft,
                  child: RepaintBoundary(
                    key: boundary,
                    child: BlurredPhotoTile(
                      blurUrl: Uri.parse('https://api.test/p/white'),
                      revealAt: DateTime.utc(2026, 12, 3, 9),
                      onImageFailed: () {},
                      width: size.width,
                      height: size.height,
                      radius: 0,
                    ),
                  ),
                ),
              ),
            ),
          );
          for (var i = 0; i < 10; i++) {
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 30)),
            );
            await tester.pump();
          }
          final render =
              boundary.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          late ui.Image image;
          late ByteData bytes;
          await tester.runAsync(() async {
            image = await render.toImage();
            bytes = (await image.toByteData())!;
          });
          Color pixel(Offset at) {
            final i = (at.dy.round() * image.width + at.dx.round()) * 4;
            return Color.fromARGB(
              255,
              bytes.getUint8(i),
              bytes.getUint8(i + 1),
              bytes.getUint8(i + 2),
            );
          }

          // The photo really arrived: its edge is the shaded white, not an empty frame.
          expect(
            pixel(Offset(4, size.height / 2)).computeLuminance(),
            greaterThan(0.2),
          );

          void readable(Finder finder, Color ink, double atLeast) {
            final rect = tester.getRect(finder);
            final behind = pixel(Offset(rect.left - 3, rect.center.dy));
            expect(
              _contrast(Color.alphaBlend(ink, behind), behind),
              greaterThanOrEqualTo(atLeast),
              reason: '$finder over $behind',
            );
          }

          for (final text in tester.widgetList<Text>(find.byType(Text))) {
            readable(find.byWidget(text), text.style!.color!, 4.5);
          }
          final lock = tester.widget<Icon>(find.byIcon(Icons.lock_outline));
          readable(find.byIcon(Icons.lock_outline), lock.color!, 3);
        },
      );
    }
  });
}
