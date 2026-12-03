import 'dart:convert';

import 'package:commandvibe/core/api/api_client.dart';
import 'package:commandvibe/core/platform/photo_source.dart';
import 'package:commandvibe/features/calendar/data/calendar_models.dart';
import 'package:commandvibe/features/feed/data/feed_models.dart';
import 'package:commandvibe/features/feed/ui/feed_card.dart';
import 'package:commandvibe/features/photos/data/photos_models.dart';
import 'package:commandvibe/features/photos/data/photos_repository.dart';
import 'package:commandvibe/features/photos/ui/my_photo_section.dart';
import 'package:commandvibe/features/photos/ui/photo_caption.dart';
import 'package:commandvibe/features/photos/ui/photo_viewer_view.dart';
import 'package:commandvibe/features/photos/ui/submit_sheet.dart';
import 'package:commandvibe/features/photos/ui/submit_view_model.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../core/api_client_test.dart' show MemorySessionStore;
import 'fake_photos_repository.dart';
import 'photos_widgets_test.dart' show app;

const _vase = 'Моя ваза 🏺';

Map<String, Object?> _view({String? caption}) => {
  'memberId': 'm1',
  'displayName': 'Ira',
  'submittedAt': '2026-12-01T08:00:00.000Z',
  'access': 'full',
  'likes': {'count': 0, 'mine': false, 'canLike': false},
  'commentCount': 0,
  'photoUrl': '/p/photo',
  'blurUrl': '/p/blur',
  'width': 800,
  'height': 600,
  'mine': true,
  'version': 'v2',
  'caption': ?caption,
};

void main() {
  group('ApiPhotosRepository caption', () {
    late List<http.Request> seen;

    PhotosRepository repository() => ApiPhotosRepository(
      ApiClient(
        baseUri: Uri.parse('https://api.test'),
        sessionStore: MemorySessionStore(),
        client: MockClient((request) async {
          seen.add(request);
          return http.Response(
            jsonEncode(_view(caption: _vase)),
            201,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );

    setUp(() => seen = []);

    test('should send the caption percent-encoded in a header', () async {
      final item = await repository().submit(
        'g1',
        0,
        aPicked(aJpeg()),
        caption: _vase,
      );
      expect(
        seen.single.headers['x-photo-caption'],
        Uri.encodeComponent(_vase),
      );
      expect(item.caption, _vase);
    });

    test('should send no header without a caption', () async {
      await repository().submit('g1', 0, aPicked(aJpeg()));
      expect(seen.single.headers.containsKey('x-photo-caption'), isFalse);
    });

    test('should send an empty header to clear the caption', () async {
      await repository().submit(
        'g1',
        0,
        aPicked(aJpeg()),
        replaces: 'v1',
        caption: '',
      );
      expect(seen.single.headers['x-photo-caption'], '');
    });

    test('should change the caption of a version', () async {
      final item = await repository().setCaption('g1', 0, 'v1', _vase);
      expect(seen.single.method, 'PUT');
      expect(seen.single.url.path, '/groups/g1/days/0/submission/caption');
      expect(jsonDecode(seen.single.body), {'caption': _vase, 'version': 'v1'});
      expect(item.caption, _vase);
    });
  });

  group('SubmitSheetBody caption', () {
    late FakePhotosRepository repository;
    late FakePhotoSource source;

    SubmitViewModel model({String? caption}) => SubmitViewModel(
      repository,
      source,
      groupId: 'g1',
      dayIndex: 0,
      initialCaption: caption,
    );

    setUp(() {
      repository = FakePhotosRepository();
      source = FakePhotoSource(aPicked(aJpeg(), origin: PhotoOrigin.camera));
    });

    testWidgets('should send the typed caption with the photo', (tester) async {
      final viewModel = model();
      addTearDown(viewModel.dispose);
      await tester.pumpWidget(app(SubmitSheetBody(viewModel: viewModel)));

      final field = tester.widget<TextField>(
        find.byKey(const Key('caption-field')),
      );
      expect(field.maxLength, 140);
      await tester.enterText(find.byKey(const Key('caption-field')), _vase);
      await tester.tap(find.byKey(const Key('pick-camera')));
      await tester.pumpAndSettle();

      expect(repository.submits.single.caption, _vase);
    });

    testWidgets('should send no caption when the field stays empty', (
      tester,
    ) async {
      final viewModel = model();
      addTearDown(viewModel.dispose);
      await tester.pumpWidget(app(SubmitSheetBody(viewModel: viewModel)));

      await tester.tap(find.byKey(const Key('pick-camera')));
      await tester.pumpAndSettle();

      expect(repository.submits.single.caption, isNull);
    });

    testWidgets(
      'should start from the caption of the photo it replaces and clear it',
      (tester) async {
        final viewModel = model(caption: _vase);
        addTearDown(viewModel.dispose);
        await tester.pumpWidget(app(SubmitSheetBody(viewModel: viewModel)));

        expect(find.text(_vase), findsOneWidget);
        await tester.enterText(find.byKey(const Key('caption-field')), '');
        await tester.tap(find.byKey(const Key('pick-camera')));
        await tester.pumpAndSettle();

        expect(repository.submits.single.caption, '');
      },
    );
  });

  group('MyPhotoSection caption', () {
    Future<List<String>> show(WidgetTester tester, DaySubmissions day) async {
      final taps = <String>[];
      await tester.pumpWidget(
        app(
          MyPhotoSection(
            day: day,
            loadFailed: false,
            onSubmit: () => taps.add('submit'),
            onOpen: (_) {},
            onImageFailed: () {},
            onEditCaption: () => taps.add('caption'),
          ),
        ),
      );
      return taps;
    }

    SubmissionItem mine({String? caption, String status = 'visible'}) =>
        aSubmission(
          mine: true,
          version: 'v1',
          status: status,
          caption: caption,
        );

    testWidgets(
      'should show my caption and offer to change it before the reveal',
      (tester) async {
        final taps = await show(tester, aDay(mine: mine(caption: _vase)));

        expect(find.text(_vase), findsOneWidget);
        await tester.ensureVisible(find.byKey(const Key('edit-caption')));
        await tester.tap(find.byKey(const Key('edit-caption')));
        expect(taps, ['caption']);
        expect(find.text('Змінити підпис'), findsOneWidget);
      },
    );

    testWidgets('should offer to add a caption to a photo without one', (
      tester,
    ) async {
      await show(tester, aDay(mine: mine()));
      expect(find.byKey(const Key('edit-caption')), findsOneWidget);
      expect(find.byKey(const Key('my-caption')), findsNothing);
    });

    testWidgets('should keep the caption as it is after the reveal', (
      tester,
    ) async {
      await show(tester, aDay(revealed: true, mine: mine(caption: _vase)));
      expect(find.text(_vase), findsOneWidget);
      expect(find.byKey(const Key('edit-caption')), findsNothing);
    });

    testWidgets('should not offer a change on a hidden photo', (tester) async {
      await show(
        tester,
        aDay(
          mine: mine(caption: _vase, status: 'hidden'),
        ),
      );
      expect(find.byKey(const Key('edit-caption')), findsNothing);
    });
  });

  group('Caption under a photo', () {
    FeedItem item({required bool full, String? caption}) => FeedItem(
      photo: aSubmission(
        name: 'Олена',
        access: full ? PhotoAccess.full : PhotoAccess.blur,
        caption: caption,
      ),
      dayIndex: 0,
      taskTitle: const TaskText(uk: 'Ваза'),
      revealAt: DateTime.utc(2026, 12, 4, 7),
    );

    String captionText(WidgetTester tester) => tester
        .widget<RichText>(
          find.descendant(
            of: find.byKey(const Key('photo-caption')),
            matching: find.byType(RichText),
          ),
        )
        .text
        .toPlainText();

    testWidgets('should follow the author name in the feed', (tester) async {
      await tester.pumpWidget(
        app(
          FeedCard(
            item: item(full: true, caption: 'Моя ваза'),
            onOpen: () {},
            onImageFailed: () {},
          ),
        ),
      );
      expect(captionText(tester), 'Олена Моя ваза');
    });

    testWidgets('should show nothing under a photo without a caption', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          FeedCard(item: item(full: true), onOpen: () {}, onImageFailed: () {}),
        ),
      );
      expect(find.byKey(const Key('photo-caption')), findsNothing);
    });

    testWidgets('should show it on the photo page', (tester) async {
      await tester.pumpWidget(
        app(
          PhotoViewerBody(
            item: aSubmission(name: 'Олена', caption: 'Моя ваза'),
            onReport: (_) async {},
            onHide: (_) async {},
            onDismiss: () async {},
            onImageFailed: () {},
          ),
          scrolls: false,
        ),
      );
      expect(captionText(tester), 'Олена Моя ваза');
    });
  });

  group('askCaption', () {
    Future<String? Function()> open(
      WidgetTester tester,
      String? initial,
    ) async {
      String? result = 'unset';
      await tester.pumpWidget(
        app(
          Builder(
            builder: (context) => TextButton(
              onPressed: () async =>
                  result = await askCaption(context, initial: initial),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      return () => result;
    }

    testWidgets('should start from the caption and give back the edited one', (
      tester,
    ) async {
      final result = await open(tester, _vase);
      expect(find.text(_vase), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('caption-dialog-field')),
        '  Не чашка  ',
      );
      await tester.tap(find.byKey(const Key('caption-save')));
      await tester.pumpAndSettle();
      expect(result(), 'Не чашка');
    });

    testWidgets('should give back nothing when cancelled', (tester) async {
      final result = await open(tester, null);
      await tester.tap(find.text('Скасувати'));
      await tester.pumpAndSettle();
      expect(result(), isNull);
    });
  });

  group('captionErrorText', () {
    test(
      'should say the photo changed rather than blame the network',
      () async {
        final l10n = await AppLocalizations.delegate.load(const Locale('uk'));
        expect(
          captionErrorText(l10n, 'version_mismatch'),
          l10n.photoErrChanged,
        );
        expect(
          captionErrorText(l10n, 'reveal_passed'),
          l10n.photoErrRevealPassed,
        );
        expect(captionErrorText(l10n, null), l10n.photoErrNetwork);
      },
    );
  });

  group('askCaption title', () {
    testWidgets('should say add for a photo without a caption', (tester) async {
      await tester.pumpWidget(
        app(
          Builder(
            builder: (context) => TextButton(
              onPressed: () => askCaption(context),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('Додати підпис'), findsOneWidget);
      expect(find.text('Змінити підпис'), findsNothing);
    });
  });
}
