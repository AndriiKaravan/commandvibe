import 'dart:async';
import 'dart:typed_data';
import 'package:commandvibe/core/api/api_exception.dart';
import 'package:commandvibe/core/platform/photo_drop.dart';
import 'package:commandvibe/features/photos/data/photos_models.dart';
import 'package:commandvibe/features/photos/ui/blurred_photo_tile.dart';
import 'package:commandvibe/features/photos/ui/my_photo_section.dart';
import 'package:commandvibe/features/photos/ui/photo_viewer_view.dart';
import 'package:commandvibe/features/photos/ui/submit_sheet.dart';
import 'package:commandvibe/features/photos/ui/submit_view_model.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_photos_repository.dart';

Widget app(
  Widget child, {
  Locale locale = const Locale('uk'),
  bool scrolls = true,
}) => MaterialApp(
  locale: locale,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: scrolls ? SingleChildScrollView(child: child) : child),
);

void main() {
  group('BlurredPhotoTile', () {
    testWidgets('should invite to do the task and say when the photo opens', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          BlurredPhotoTile(
            blurUrl: Uri.parse('https://api.test/p/blur'),
            // A local time, so the text does not depend on the machine's zone.
            revealAt: DateTime(2026, 12, 3, 9),
            onImageFailed: () {},
          ),
        ),
      );
      expect(find.text('Виконай завдання — і побач одразу'), findsOneWidget);
      expect(find.text('або відкриється 3 грудня о 9:00'), findsOneWidget);
    });
  });

  group('MyPhotoSection', () {
    Future<List<String>> show(WidgetTester tester, DaySubmissions day) async {
      final taps = <String>[];
      await tester.pumpWidget(
        app(
          MyPhotoSection(
            day: day,
            loadFailed: false,
            onSubmit: () => taps.add('submit'),
            onOpen: (item) => taps.add('open:${item.memberId}'),
            onImageFailed: () {},
          ),
        ),
      );
      return taps;
    }

    testWidgets('should offer to do the task while there is no photo', (
      tester,
    ) async {
      final taps = await show(tester, aDay(canSubmit: true));

      await tester.tap(find.byKey(const Key('submit-photo')));

      expect(taps, ['submit']);
      expect(find.text('Виконано'), findsNothing);
    });

    testWidgets('should keep the submit button as wide as its label', (
      tester,
    ) async {
      await show(tester, aDay(canSubmit: true));

      expect(
        tester.getSize(find.byKey(const Key('submit-photo'))).width,
        lessThan(tester.getSize(find.byType(MyPhotoSection)).width / 2),
      );
    });

    testWidgets('should show my photo and let me change it before the reveal', (
      tester,
    ) async {
      final taps = await show(
        tester,
        aDay(canSubmit: false, mine: aSubmission(mine: true, version: 'v1')),
      );

      expect(find.text('Виконано'), findsOneWidget);
      expect(find.byKey(const Key('my-photo')), findsOneWidget);
      await tester.ensureVisible(find.text('Змінити фото'));
      await tester.tap(find.text('Змінити фото'));
      expect(taps, ['submit']);
    });

    testWidgets('should open my photo on a tap', (tester) async {
      final taps = await show(
        tester,
        aDay(canSubmit: false, mine: aSubmission(mine: true, version: 'v1')),
      );

      await tester.tap(find.byKey(const Key('my-photo')));

      expect(taps, ['open:m1']);
    });

    testWidgets('should not offer a change after the reveal', (tester) async {
      await show(
        tester,
        aDay(
          canSubmit: false,
          revealed: true,
          mine: aSubmission(mine: true, version: 'v1'),
        ),
      );

      expect(find.text('Змінити фото'), findsNothing);
    });

    testWidgets('should not list the photos of others', (tester) async {
      await show(tester, aDay(items: [aSubmission(memberId: 'm2')]));

      expect(find.byType(Image), findsNothing);
      expect(find.text('Вже виконали'), findsNothing);
    });

    testWidgets('should take no room for someone with nothing to do', (
      tester,
    ) async {
      await show(tester, aDay(canSubmit: false, items: [aSubmission()]));

      expect(tester.getSize(find.byType(MyPhotoSection)).height, 0);
    });

    testWidgets('should remind that late submissions are still possible', (
      tester,
    ) async {
      await show(tester, aDay(canSubmit: true, revealed: true));

      expect(
        find.text('Ще можна виконати — до кінця челенджу'),
        findsOneWidget,
      );
    });
  });

  group('PhotoViewerBody', () {
    Future<void> show(WidgetTester tester, SubmissionItem item) async {
      await tester.pumpWidget(
        app(
          PhotoViewerBody(
            item: item,
            onReport: (_) async {},
            onHide: (_) async {},
            onDismiss: () async {},
            onImageFailed: () {},
          ),
          scrolls: false,
        ),
      );
    }

    testWidgets('should let the author keep their photo out of the final', (
      tester,
    ) async {
      final changes = <bool>[];
      await tester.pumpWidget(
        app(
          PhotoViewerBody(
            item: aSubmission(mine: true),
            onReport: (_) async {},
            onHide: (_) async {},
            onDismiss: () async {},
            onImageFailed: () {},
            onHideFromFinal: (hidden) async => changes.add(hidden),
          ),
          scrolls: false,
        ),
      );
      await tester.tap(find.byKey(const Key('photo-more')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('hide-from-final')));
      await tester.pumpAndSettle();
      expect(changes, [true]);
    });

    testWidgets('should show the author who viewed the photo', (tester) async {
      await show(
        tester,
        aSubmission(
          mine: true,
          views: const PhotoViews(count: 2, total: 4, names: ['Taras', 'Olya']),
        ),
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('photo-views')),
          matching: find.text('2'),
        ),
        findsOneWidget,
      );
      expect(find.byTooltip('Переглянули: 2'), findsOneWidget);
      await tester.tap(find.byKey(const Key('photo-views')));
      await tester.pumpAndSettle();
      expect(find.text('Taras'), findsOneWidget);
      expect(find.text('Olya'), findsOneWidget);
    });

    testWidgets('should not show views on a photo of someone else', (
      tester,
    ) async {
      await show(tester, aSubmission());
      expect(find.byKey(const Key('photo-views')), findsNothing);
    });

    testWidgets('should show the organizer the earlier-taken mark', (
      tester,
    ) async {
      await show(
        tester,
        aSubmission(
          moderation: const Moderation(
            takenBefore: true,
            source: 'gallery',
            openComplaints: 0,
          ),
        ),
      );
      expect(find.text('Знято раніше, ніж відкрито завдання'), findsOneWidget);
      expect(find.text('З галереї'), findsNothing);
      expect(find.text('Поскаржитись'), findsNothing);
      await tester.tap(find.byKey(const Key('photo-more')));
      await tester.pumpAndSettle();
      expect(find.text('З галереї'), findsOneWidget);
      expect(find.text('Приховати'), findsOneWidget);
    });

    testWidgets('should show a member only the way to report', (tester) async {
      await show(tester, aSubmission());
      expect(find.text('Знято раніше, ніж відкрито завдання'), findsNothing);
      expect(find.text('Приховати'), findsNothing);
      expect(find.text('Поскаржитись'), findsOneWidget);
    });

    testWidgets('should not offer to report your own photo', (tester) async {
      await show(tester, aSubmission(mine: true, version: 'v1'));
      expect(find.text('Поскаржитись'), findsNothing);
    });

    testWidgets(
      'should block the author of someone else\'s photo once confirmed',
      (tester) async {
        var blocks = 0;
        await tester.pumpWidget(
          app(
            PhotoViewerBody(
              item: aSubmission(),
              onReport: (_) async {},
              onHide: (_) async {},
              onDismiss: () async {},
              onImageFailed: () {},
              onBlock: () async => blocks++,
            ),
            scrolls: false,
          ),
        );

        await tester.ensureVisible(find.byKey(const Key('block-author')));
        await tester.tap(find.byKey(const Key('block-author')));
        await tester.pumpAndSettle();
        expect(blocks, 0);
        await tester.tap(find.widgetWithText(FilledButton, 'Заблокувати'));
        await tester.pumpAndSettle();

        expect(blocks, 1);
      },
    );

    testWidgets('should not offer to block on my photo or to the organizer', (
      tester,
    ) async {
      for (final item in [
        aSubmission(mine: true, version: 'v1'),
        aSubmission(
          moderation: const Moderation(
            takenBefore: false,
            source: 'camera',
            openComplaints: 0,
          ),
        ),
      ]) {
        await tester.pumpWidget(
          app(
            PhotoViewerBody(
              item: item,
              onReport: (_) async {},
              onHide: (_) async {},
              onDismiss: () async {},
              onImageFailed: () {},
              onBlock: () async {},
            ),
            scrolls: false,
          ),
        );
        expect(find.byKey(const Key('block-author')), findsNothing);
      }
    });
  });

  group('SubmitSheetBody drops', () {
    late StreamController<PhotoDropEvent> events;
    late FakePhotosRepository repository;
    late SubmitViewModel model;

    setUp(() {
      events = StreamController<PhotoDropEvent>.broadcast();
      repository = FakePhotosRepository();
      model = SubmitViewModel(
        repository,
        FakePhotoSource(aPicked(aJpeg())),
        groupId: 'g1',
        dayIndex: 0,
      );
    });

    tearDown(() async {
      model.dispose();
      await events.close();
    });

    Future<void> pump(
      WidgetTester tester, {
      bool cameraOnly = false,
      bool isWeb = true,
    }) => tester.pumpWidget(
      app(
        SubmitSheetBody(
          viewModel: model,
          cameraOnly: cameraOnly,
          isWeb: isWeb,
          drops: _FakeDrops(events.stream),
        ),
      ),
    );

    testWidgets('should light the zone while a file is dragged over', (
      tester,
    ) async {
      await pump(tester);
      expect(find.text('Або перетягни фото сюди'), findsOneWidget);

      events.add(const PhotoDropHover(active: true));
      await tester.pump();
      expect(find.text('Відпусти, щоб завантажити'), findsOneWidget);

      events.add(const PhotoDropHover(active: false));
      await tester.pump();
      expect(find.text('Або перетягни фото сюди'), findsOneWidget);
    });

    testWidgets('should send a dropped photo', (tester) async {
      await pump(tester);

      events.add(PhotoDropped(aPicked(aJpeg()), count: 1));
      await tester.pumpAndSettle();

      expect(repository.submits, hasLength(1));
    });

    testWidgets(
      'should close only the sheet when the zone rebuilds after the send',
      (tester) async {
        await tester.pumpWidget(
          app(
            Builder(
              builder: (context) => TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => Scaffold(
                      body: SubmitSheetBody(
                        viewModel: model,
                        closeOnDone: true,
                        isWeb: true,
                        drops: _FakeDrops(events.stream),
                      ),
                    ),
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        );
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();

        events.add(PhotoDropped(aPicked(aJpeg()), count: 1));
        await tester.pump();
        await tester.pump();
        events.add(const PhotoDropHover(active: true));
        await tester.pumpAndSettle();

        expect(find.text('open'), findsOneWidget);
      },
    );

    testWidgets(
      'should not flash the pick buttons between the send and the close',
      (tester) async {
        await tester.pumpWidget(
          app(
            Builder(
              builder: (context) => TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => Scaffold(
                      body: SubmitSheetBody(
                        viewModel: model,
                        closeOnDone: true,
                      ),
                    ),
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        );
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('pick-gallery')));
        // The frame in which the send has finished and the sheet is not yet closed.
        var flashed = false;
        for (var i = 0; i < 6; i++) {
          await tester.pump();
          flashed =
              flashed ||
              find.byKey(const Key('pick-gallery')).evaluate().isNotEmpty &&
                  model.state is SubmitDone;
        }
        await tester.pumpAndSettle();

        expect(flashed, isFalse);
      },
    );

    testWidgets('should explain a dropped file refused before reading', (
      tester,
    ) async {
      await pump(tester);

      events.add(const PhotoDropRefused(PhotoDropFailure.tooLarge));
      await tester.pumpAndSettle();

      expect(find.textContaining('завелике'), findsOneWidget);
      expect(repository.submits, isEmpty);
    });

    testWidgets('should explain an invalid drop and send nothing', (
      tester,
    ) async {
      await pump(tester);

      events.add(
        PhotoDropped(
          aPicked(Uint8List.fromList('hello world'.codeUnits)),
          count: 1,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Не вдалося прочитати фото — обери інше'),
        findsOneWidget,
      );
      expect(repository.submits, isEmpty);
    });

    testWidgets('should not take drops when the group asks for the camera', (
      tester,
    ) async {
      await pump(tester, cameraOnly: true);

      events.add(PhotoDropped(aPicked(aJpeg()), count: 1));
      await tester.pumpAndSettle();

      expect(repository.submits, isEmpty);
      expect(find.textContaining('Перетягування вимкнене'), findsOneWidget);
      expect(find.text('Або перетягни фото сюди'), findsNothing);
    });

    testWidgets('should offer no dragging in the apps', (tester) async {
      await pump(tester, isWeb: false);

      expect(find.text('Або перетягни фото сюди'), findsNothing);
    });
  });

  group('SubmitSheetBody', () {
    SubmitViewModel aModel() {
      final model = SubmitViewModel(
        FakePhotosRepository(),
        FakePhotoSource(aPicked(aJpeg())),
        groupId: 'g1',
        dayIndex: 0,
      );
      addTearDown(model.dispose);
      return model;
    }

    testWidgets(
      'should offer only the camera in the app of a camera-only group',
      (tester) async {
        await tester.pumpWidget(
          app(
            SubmitSheetBody(
              viewModel: aModel(),
              cameraOnly: true,
              isWeb: false,
            ),
          ),
        );
        expect(find.byKey(const Key('pick-camera')), findsOneWidget);
        expect(find.byKey(const Key('pick-gallery')), findsNothing);
        expect(find.text('У цій грі — лише фото з камери'), findsOneWidget);
      },
    );

    testWidgets(
      'should keep the gallery on the web and explain the rule works in the apps',
      (tester) async {
        await tester.pumpWidget(
          app(
            SubmitSheetBody(viewModel: aModel(), cameraOnly: true, isWeb: true),
          ),
        );
        expect(find.byKey(const Key('pick-gallery')), findsOneWidget);
        expect(find.textContaining('лише в застосунку'), findsOneWidget);
      },
    );

    testWidgets(
      'should show the organizer a photo that breaks the camera rule',
      (tester) async {
        await tester.pumpWidget(
          app(
            PhotoViewerBody(
              item: aSubmission(
                moderation: const Moderation(
                  takenBefore: false,
                  offRule: true,
                  source: 'gallery',
                  openComplaints: 0,
                ),
              ),
              onReport: (_) async {},
              onHide: (_) async {},
              onDismiss: () async {},
              onImageFailed: () {},
            ),
            scrolls: false,
          ),
        );
        expect(
          find.text('Не з камери, хоча гра — лише з камери'),
          findsOneWidget,
        );
      },
    );

    testWidgets('should show the exact too-large message', (tester) async {
      final model = SubmitViewModel(
        FakePhotosRepository(),
        FakePhotoSource(aPicked(aJpeg(SubmitViewModel.maxUploadBytes + 1))),
        groupId: 'g1',
        dayIndex: 0,
      );
      addTearDown(model.dispose);
      await tester.pumpWidget(app(SubmitSheetBody(viewModel: model)));
      await tester.tap(find.text('Обрати з галереї'));
      await tester.pump();
      await tester.pump();
      expect(
        find.text('Фото завелике — зніми ще раз або обери менше'),
        findsOneWidget,
      );
    });

    testWidgets('should ask before replacing an existing photo', (
      tester,
    ) async {
      final repository = FakePhotosRepository()
        ..submitErrors = [
          ApiException(
            409,
            code: 'already_submitted',
            details: {'version': 'v1'},
          ),
        ];
      final model = SubmitViewModel(
        repository,
        FakePhotoSource(aPicked(aJpeg())),
        groupId: 'g1',
        dayIndex: 0,
      );
      addTearDown(model.dispose);
      await tester.pumpWidget(app(SubmitSheetBody(viewModel: model)));
      await tester.tap(find.text('Зняти'));
      await tester.pump();
      await tester.pump();
      expect(find.text('Замінити фото? Попереднє зникне'), findsOneWidget);
    });
  });

  group('ViewRecorder', () {
    test(
      'should send one look per photo of someone else seen in full',
      () async {
        final repository = FakePhotosRepository();
        final recorder = ViewRecorder(repository, groupId: 'g1', dayIndex: 0);
        await recorder.seen(aSubmission(memberId: 'a'));
        await recorder.seen(aSubmission(memberId: 'a'));
        await recorder.seen(
          aSubmission(memberId: 'b', access: PhotoAccess.blur),
        );
        await recorder.seen(aSubmission(memberId: 'c', mine: true));
        expect(repository.views, ['a']);
      },
    );
  });
}

class _FakeDrops implements PhotoDrops {
  _FakeDrops(this.events);

  @override
  final Stream<PhotoDropEvent> events;
}
