import 'dart:ui' show PointerDeviceKind;
import 'package:commandvibe/core/theme/app_theme.dart';
import 'package:commandvibe/features/comments/ui/comments_section.dart';
import 'package:commandvibe/features/photos/data/photos_models.dart';
import 'package:commandvibe/features/photos/ui/photo_pager.dart';
import 'package:commandvibe/features/photos/ui/photo_viewer_view.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_photos_repository.dart';

Future<void> _pump(WidgetTester tester, Widget child, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('uk'),
      theme: AppTheme.light(blur: false),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: child),
    ),
  );
}

PhotoViewerBody _body(
  SubmissionItem item, {
  String? dayLabel,
  Widget? comments,
}) => PhotoViewerBody(
  item: item,
  dayLabel: dayLabel,
  comments: comments,
  onReport: (_) async {},
  onHide: (_) async {},
  onDismiss: () async {},
  onImageFailed: () {},
  onLike: (_) async {},
);

const _wide = Size(1440, 900);

void main() {
  group('PhotoViewerBody under a translucent title bar', () {
    testWidgets(
      'should leave the bar its room only once in a low wide window',
      (tester) async {
        await _pump(
          tester,
          Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(padding: const EdgeInsets.only(top: 80)),
              child: _body(aSubmission(name: 'Олена')),
            ),
          ),
          const Size(1366, 650),
        );

        final panelTop = tester.getTopLeft(
          find.byKey(const Key('viewer-panel')),
        );
        final nameTop = tester.getTopLeft(find.text('Олена'));
        expect(nameTop.dy - panelTop.dy, lessThan(48));
      },
    );
  });

  group('PhotoViewerBody photo', () {
    testWidgets(
      'should hold a placeholder in the frame until the photo is in',
      (tester) async {
        await _pump(tester, _body(aSubmission(name: 'Олена')), _wide);

        expect(
          find.descendant(
            of: find.byKey(const Key('viewer-photo')),
            matching: find.byKey(const Key('viewer-photo-placeholder')),
          ),
          findsOneWidget,
        );
      },
    );
  });

  group('PhotoViewerBody panel', () {
    testWidgets('should put the author and the day with its task at the top', (
      tester,
    ) async {
      await _pump(
        tester,
        _body(aSubmission(name: 'Олена'), dayLabel: 'День 7 · Обмін речами'),
        _wide,
      );

      final panel = tester.getRect(find.byKey(const Key('viewer-panel')));
      final name = tester.getRect(find.text('Олена'));
      final day = tester.getRect(find.text('День 7 · Обмін речами'));
      expect(panel.contains(name.topLeft), isTrue);
      expect(name.top, lessThan(day.top));
    });

    testWidgets('should keep likes and views of one\'s own photo in one row', (
      tester,
    ) async {
      await _pump(
        tester,
        _body(
          aSubmission(
            mine: true,
            views: const PhotoViews(count: 2, total: 4, names: ['Тарас']),
          ),
        ),
        _wide,
      );

      final like = tester.getRect(find.byKey(const ValueKey('like-m1')));
      final views = tester.getRect(find.byKey(const Key('photo-views')));
      expect((like.center.dy - views.center.dy).abs(), lessThan(8));
    });

    testWidgets(
      'should keep the comment field at the bottom of a phone, above the keyboard',
      (tester) async {
        await _pump(
          tester,
          _body(
            aSubmission(),
            comments: CommentsLayout(
              title: 'Коментарі',
              list: Column(
                children: [for (var i = 0; i < 40; i++) Text('коментар $i')],
              ),
              input: const TextField(key: Key('comment-field')),
            ),
          ),
          const Size(400, 800),
        );
        final resting = tester.getRect(find.byKey(const Key('comment-field')));
        expect(resting.bottom, greaterThan(760));

        tester.view.viewInsets = const FakeViewPadding(bottom: 300);
        addTearDown(tester.view.resetViewInsets);
        await tester.pump();

        final raised = tester.getRect(find.byKey(const Key('comment-field')));
        expect(raised.bottom, lessThanOrEqualTo(500));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'should keep likes and the more menu in one row, the menu last',
      (tester) async {
        await _pump(
          tester,
          PhotoViewerBody(
            item: aSubmission(mine: true),
            onReport: (_) async {},
            onHide: (_) async {},
            onDismiss: () async {},
            onImageFailed: () {},
            onLike: (_) async {},
            onHideFromFinal: (_) async {},
          ),
          const Size(400, 800),
        );

        final like = tester.getRect(find.byKey(const ValueKey('like-m1')));
        final more = tester.getRect(find.byKey(const Key('photo-more')));
        expect((like.center.dy - more.center.dy).abs(), lessThan(8));
        expect(more.left, greaterThan(like.right));
      },
    );

    testWidgets(
      'should leave nothing under the comment field, moderation facts under the photo',
      (tester) async {
        await _pump(
          tester,
          _body(
            aSubmission(
              moderation: const Moderation(
                takenBefore: true,
                source: 'camera',
                openComplaints: 0,
              ),
            ),
            comments: const CommentsLayout(
              title: 'Коментарі',
              list: SizedBox(height: 40),
              input: TextField(key: Key('comment-field')),
            ),
          ),
          const Size(400, 800),
        );

        final field = tester.getRect(find.byKey(const Key('comment-field')));
        final photo = tester.getRect(find.byKey(const Key('viewer-photo')));
        final warning = tester.getRect(
          find.text('Знято раніше, ніж відкрито завдання'),
        );
        expect(warning.top, greaterThanOrEqualTo(photo.bottom));
        expect(warning.bottom, lessThan(field.top));
        expect(field.bottom, greaterThan(760));
        expect(find.text('Приховати'), findsNothing);
        expect(find.text('Знято камерою'), findsNothing);

        await tester.tap(find.byKey(const Key('photo-more')));
        await tester.pumpAndSettle();

        expect(find.text('Знято камерою'), findsOneWidget);
        expect(find.text('Приховати'), findsOneWidget);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('../../goldens/photo_menu_moderator.png'),
        );
      },
    );

    testWidgets('should offer no menu to someone else without moderation', (
      tester,
    ) async {
      await _pump(tester, _body(aSubmission()), const Size(400, 800));

      expect(find.byKey(const Key('photo-more')), findsNothing);
    });

    testWidgets('should pin the comment field to the bottom of the panel', (
      tester,
    ) async {
      await _pump(
        tester,
        _body(
          aSubmission(),
          comments: CommentsLayout(
            title: 'Коментарі',
            list: Column(
              children: [for (var i = 0; i < 40; i++) Text('коментар $i')],
            ),
            input: const TextField(key: Key('comment-field')),
          ),
        ),
        _wide,
      );

      final panel = tester.getRect(find.byKey(const Key('viewer-panel')));
      final field = tester.getRect(find.byKey(const Key('comment-field')));
      final report = tester.getRect(find.text('Поскаржитись'));
      expect(field.bottom, lessThan(report.top));
      expect(report.bottom, lessThanOrEqualTo(panel.bottom));
      // The list scrolls inside the panel; nothing overflows.
      expect(tester.takeException(), isNull);
    });

    testWidgets('should keep the report button quiet, below the comments', (
      tester,
    ) async {
      await _pump(
        tester,
        _body(
          aSubmission(),
          comments: const CommentsLayout(
            title: 'Коментарі',
            list: Text('поки порожньо'),
            input: TextField(key: Key('comment-field')),
          ),
        ),
        _wide,
      );

      expect(
        tester.getRect(find.text('Поскаржитись')).top,
        greaterThan(
          tester.getRect(find.byKey(const Key('comment-field'))).bottom,
        ),
      );
    });

    testWidgets('should not overflow on a short window with large text', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1024, 300);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('uk'),
          theme: AppTheme.light(blur: false),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: Scaffold(
            body: _body(
              aSubmission(mine: true),
              dayLabel: 'День 7 · Обмін речами',
              comments: const CommentsLayout(
                title: 'Коментарі',
                list: Text('поки порожньо'),
                input: TextField(key: Key('comment-field')),
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.byKey(const Key('comment-field')));
      await tester.pump();
      final panel = tester.getRect(find.byKey(const Key('viewer-panel')));
      final field = tester.getRect(find.byKey(const Key('comment-field')));
      expect(field.top, greaterThanOrEqualTo(panel.top));
      expect(field.bottom, lessThanOrEqualTo(panel.bottom));
    });

    testWidgets('should stay a plain list on a phone', (tester) async {
      await _pump(
        tester,
        _body(aSubmission(name: 'Олена'), dayLabel: 'День 7 · Обмін речами'),
        const Size(375, 800),
      );

      expect(find.byKey(const Key('viewer-panel')), findsNothing);
      expect(find.text('Олена'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('PhotoPager arrows', () {
    Future<void> pumpPager(WidgetTester tester, Size size) => _pump(
      tester,
      PhotoPager(
        items: [
          aSubmission(memberId: 'a', name: 'Перша'),
          aSubmission(memberId: 'b', name: 'Друга'),
          aSubmission(memberId: 'c', name: 'Третя'),
        ],
        initialMemberId: 'a',
        pageBuilder: (context, item) => _body(item),
      ),
      size,
    );

    testWidgets('should show an arrow only where there is another photo', (
      tester,
    ) async {
      await pumpPager(tester, _wide);

      expect(find.byKey(const Key('viewer-previous')), findsNothing);
      expect(find.byKey(const Key('viewer-next')), findsOneWidget);

      await tester.tap(find.byKey(const Key('viewer-next')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('viewer-previous')), findsOneWidget);
      expect(find.byKey(const Key('viewer-next')), findsOneWidget);

      await tester.tap(find.byKey(const Key('viewer-next')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('viewer-next')), findsNothing);
    });

    testWidgets(
      'should turn the page when a mouse drags it, as on a narrow web page',
      (tester) async {
        await pumpPager(tester, const Size(375, 800));
        expect(find.text('Перша'), findsOneWidget);

        await tester.drag(
          find.byType(PageView),
          const Offset(-300, 0),
          kind: PointerDeviceKind.mouse,
        );
        await tester.pumpAndSettle();

        expect(find.text('Друга'), findsOneWidget);
      },
    );

    testWidgets('should not draw arrows on a phone, where one swipes', (
      tester,
    ) async {
      await pumpPager(tester, const Size(375, 800));

      expect(find.byKey(const Key('viewer-next')), findsNothing);
      expect(find.byKey(const Key('viewer-previous')), findsNothing);
    });
  });
}
