import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:commandvibe/core/theme/app_theme.dart';
import 'package:commandvibe/features/groups/ui/invite_qr_card.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';

const _url = 'https://app.test/j/abc123';

Future<void> _pump(
  WidgetTester tester, {
  Future<void> Function(Uint8List, String, String)? onSave,
}) async {
  tester.view.physicalSize = const Size(800, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('uk'),
      home: Scaffold(
        body: SingleChildScrollView(
          child: InviteQrCard(
            inviteUrl: _url,
            groupName: 'Відділ продажів',
            onSave: onSave ?? (_, _, _) async {},
          ),
        ),
      ),
    ),
  );
}

void main() {
  group('InviteQrCard', () {
    testWidgets('should encode exactly the invite link', (tester) async {
      await _pump(tester);

      final qr = tester.widget<InviteQrBox>(find.byType(InviteQrBox));
      expect(qr.data, _url);
    });

    testWidgets('should save a PNG sheet with the code drawn on it', (
      tester,
    ) async {
      Uint8List? bytes;
      String? name;
      String? mime;
      await _pump(
        tester,
        onSave: (b, n, m) async {
          bytes = b;
          name = n;
          mime = m;
        },
      );

      await tester.runAsync(() async {
        await tester.tap(find.byKey(const Key('qr-download')));
        await Future<void>.delayed(const Duration(seconds: 2));
      });

      expect(mime, 'image/png');
      expect(name, endsWith('.png'));
      expect(bytes!.sublist(0, 4), [0x89, 0x50, 0x4E, 0x47]);
      final image = await tester.runAsync(() async {
        final codec = await ui.instantiateImageCodec(bytes!);
        return (await codec.getNextFrame()).image;
      });
      expect(image!.width, 1024);
      expect(image.height, greaterThan(1024));
      final pixels = (await tester.runAsync(
        () => image.toByteData(format: ui.ImageByteFormat.rawRgba),
      ))!;
      var dark = 0;
      for (var i = 0; i < pixels.lengthInBytes; i += 4) {
        if (pixels.getUint8(i) < 60) dark++;
      }
      expect(dark, greaterThan(50000));
    });

    testWidgets('should show the code on the whole screen and close', (
      tester,
    ) async {
      await _pump(tester);

      await tester.tap(find.byKey(const Key('qr-fullscreen')));
      await tester.pumpAndSettle();
      expect(find.byType(QrImageView), findsNWidgets(2));

      await tester.tap(find.byKey(const Key('qr-close')));
      await tester.pumpAndSettle();
      expect(find.byType(QrImageView), findsOneWidget);
    });
  });
}
