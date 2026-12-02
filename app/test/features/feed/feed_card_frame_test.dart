import 'package:commandvibe/features/feed/data/feed_models.dart';
import 'package:commandvibe/features/feed/ui/feed_card.dart';
import 'package:commandvibe/features/photos/ui/blurred_photo_tile.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

FeedItem _item({String access = 'full', int width = 1200, int height = 900}) =>
    FeedItem.fromJson({
      'memberId': 'm1',
      'displayName': 'Олена',
      'likes': {'count': 0, 'mine': false, 'canLike': true},
      'commentCount': 0,
      'submittedAt': '2026-12-02T09:00:00.000Z',
      'access': access,
      'photoUrl': access == 'full' ? '/p/photo' : null,
      'blurUrl': '/p/blur',
      'width': width,
      'height': height,
      'mine': false,
      'dayIndex': 1,
      'taskTitle': {'uk': 'Завдання'},
      'revealAt': '2026-12-02T18:00:00.000Z',
    }, Uri.parse('https://api.test'));

Future<void> _pump(WidgetTester tester, FeedItem item) async {
  tester.view.physicalSize = const Size(400, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('uk'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: ListView(
          children: [FeedCard(item: item, onOpen: () {}, onImageFailed: () {})],
        ),
      ),
    ),
  );
}

void main() {
  group('FeedCard frame', () {
    testWidgets('should keep a not yet revealed photo square cornered', (
      tester,
    ) async {
      await _pump(tester, _item(access: 'blurred'));

      final clip = tester.widget<ClipRRect>(
        find.descendant(
          of: find.byType(BlurredPhotoTile),
          matching: find.byType(ClipRRect),
        ),
      );
      expect(clip.borderRadius, BorderRadius.zero);
    });

    testWidgets('should decode a wide photo sharp enough to fill the frame', (
      tester,
    ) async {
      await _pump(tester, _item(width: 1600, height: 900));

      final image = tester.widget<Image>(
        find.descendant(
          of: find.byKey(const Key('feed-photo')),
          matching: find.byType(Image),
        ),
      );
      // Cover crops the sides, so the height has to reach the 300 px frame.
      expect((image.image as ResizeImage).width, 534);
    });
  });
}
