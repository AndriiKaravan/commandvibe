import 'package:commandvibe/features/comments/ui/comments_section.dart';
import 'dart:async';

import 'package:commandvibe/core/analytics/app_analytics.dart';
import 'package:commandvibe/core/analytics/consent_banner.dart';
import 'package:commandvibe/core/onboarding/app_tutorial_host.dart';
import 'package:commandvibe/core/onboarding/onboarding.dart';
import 'package:commandvibe/core/push/push_gateway_testing.dart';
import 'package:commandvibe/core/theme/app_theme.dart';
import 'package:commandvibe/features/calendar/data/calendar_models.dart';
import 'package:commandvibe/features/feed/data/feed_models.dart';
import 'package:commandvibe/features/feed/ui/feed_card.dart';
import 'package:commandvibe/features/notifications/data/notifications_models.dart';
import 'package:commandvibe/features/notifications/data/notifications_repository.dart';
import 'package:commandvibe/features/photos/data/photos_models.dart';
import 'package:commandvibe/features/photos/ui/photo_viewer_view.dart';
import 'package:commandvibe/features/profile/notification_settings_card.dart';
import 'package:commandvibe/features/profile/notification_settings_view_model.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ks_core/ks_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Screens as people meet them: a laptop window and a phone.
const _screens = {
  'a laptop': Size(1440, 900),
  'a wide monitor': Size(2560, 1300),
  'a phone': Size(390, 844),
};

Widget _app(Widget home) => MaterialApp(
  locale: const Locale('uk'),
  theme: AppTheme.light(blur: false),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: home),
);

Future<void> _resize(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

class _Port implements AnalyticsPort {
  @override
  Future<void> setCollection(bool enabled) async {}

  @override
  Future<void> setAdsMeasurement(bool granted) async {}

  @override
  Future<void> setRole(String? role) async {}

  @override
  Future<void> log(String name) async {}
}

class _Notifications implements NotificationsRepository {
  @override
  Future<NotificationSettings> loadSettings(String groupId) async =>
      const NotificationSettings(tasks: true, social: true, playing: true);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

SubmissionItem _photo({int width = 800, int height = 800}) => SubmissionItem(
  memberId: 'olena',
  displayName: 'Олена',
  submittedAt: DateTime.utc(2026, 12, 2),
  access: PhotoAccess.full,
  likes: const LikeInfo(count: 0, mine: false, canLike: true),
  photoUrl: Uri.parse('https://api.test/p/olena'),
  blurUrl: Uri.parse('https://api.test/p/olena-blur'),
  width: width,
  height: height,
  mine: false,
);

void main() {
  group('on a wide screen', () {
    for (final MapEntry(key: name, value: size) in _screens.entries) {
      group('on $name', () {
        testWidgets('should show both answers of the consent banner', (
          tester,
        ) async {
          await _resize(tester, size);
          SharedPreferences.setMockInitialValues({});
          final analytics = AppAnalytics.load(
            _Port(),
            await SharedPreferences.getInstance(),
          );
          await tester.pumpWidget(_app(ConsentBanner(analytics: analytics)));

          for (final key in ['analytics-decline', 'analytics-accept']) {
            final rect = tester.getRect(find.byKey(Key(key)));
            expect(
              Offset.zero & size,
              containsRect(rect),
              reason: '$key must be on the screen',
            );
          }
          expect(
            tester.getSize(find.byKey(const Key('analytics-accept'))).width,
            lessThan(360),
          );
        });

        testWidgets('should give the push offer a readable line', (
          tester,
        ) async {
          await _resize(tester, size);
          final model = NotificationSettingsViewModel(
            _Notifications(),
            FakePushService(),
            groupId: 'g1',
            syncToken: () async {},
          );
          await model.load();
          addTearDown(model.dispose);
          await tester.pumpWidget(_app(NotificationSettingsCard(model: model)));

          expect(
            tester
                .getSize(find.text('Отримувати пуші, коли застосунок закритий'))
                .width,
            greaterThan(100),
          );
          expect(
            Offset.zero & size,
            containsRect(tester.getRect(find.byKey(const Key('enable-push')))),
          );
        });

        testWidgets('should show a feed photo 4 wide by 3 high', (
          tester,
        ) async {
          await _resize(tester, size);
          await tester.pumpWidget(
            _app(
              Center(
                child: SizedBox(
                  width: size.width < 700 ? size.width : 600,
                  child: SingleChildScrollView(
                    child: FeedCard(
                      item: FeedItem(
                        photo: _photo(),
                        dayIndex: 1,
                        taskTitle: const TaskText(uk: 'Ялинка'),
                        revealAt: DateTime.utc(2026, 12, 4, 7),
                      ),
                      onOpen: () {},
                      onImageFailed: () {},
                    ),
                  ),
                ),
              ),
            ),
          );

          final photo = tester.getSize(find.byKey(const Key('feed-photo')));
          expect(photo.height, closeTo(photo.width * 3 / 4, 1));
        });

        testWidgets('should show the photo and its comments together', (
          tester,
        ) async {
          await _resize(tester, size);
          await tester.pumpWidget(
            _app(
              PhotoViewerBody(
                item: _photo(),
                onReport: (_) async {},
                onHide: (_) async {},
                onDismiss: () async {},
                onImageFailed: () {},
                comments: const CommentsLayout(
                  key: Key('comments'),
                  title: 'Коментарі',
                  list: SizedBox(height: 40),
                ),
              ),
            ),
          );

          final photo = tester.getRect(find.byKey(const Key('viewer-photo')));
          final comments = tester.getRect(find.byKey(const Key('comments')));
          final screen = Offset.zero & size;
          expect(photo.left, greaterThanOrEqualTo(screen.left));
          expect(photo.right, lessThanOrEqualTo(screen.right));
          expect(photo.bottom, lessThanOrEqualTo(screen.bottom));
          if (size.width >= 1024) {
            expect(
              comments.left,
              greaterThanOrEqualTo(photo.right),
              reason: 'the comments sit beside the photo',
            );
            expect(screen, containsRect(comments));
          } else {
            expect(photo.height, lessThanOrEqualTo(size.height * 0.6));
            expect(
              comments.top,
              lessThan(size.height),
              reason: 'the comments start on the first screen',
            );
          }
        });

        testWidgets('should keep the tutorial buttons on the screen', (
          tester,
        ) async {
          await _resize(tester, size);
          final controller = TutorialController(
            catalog: onboardingCatalog('uk'),
            installedBuild: 1,
          );
          addTearDown(controller.dispose);
          // The host sits above the app, as in app.dart.
          await tester.pumpWidget(
            MaterialApp(
              locale: const Locale('uk'),
              theme: AppTheme.light(blur: false),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              builder: (context, child) => AppTutorialHost(
                controller: controller,
                language: 'uk',
                child: child!,
              ),
              home: const Scaffold(
                body: Align(
                  alignment: Alignment.topLeft,
                  child: TutorialTarget(
                    id: OnboardingTarget.invite,
                    child: SizedBox(width: 120, height: 48),
                  ),
                ),
              ),
            ),
          );
          unawaited(controller.start(organizerOnboardingId));
          await tester.pump();
          await tester.pump(const Duration(seconds: 4));

          final next = find.text('Далі');
          expect(next, findsOneWidget);
          expect(
            Offset.zero & size,
            containsRect(tester.getRect(next)),
            reason: 'the Next button is reachable',
          );
        });
      });
    }
  });
}

/// Matches a rectangle that lies inside the expected one.
Matcher containsRect(Rect inner) => isA<Rect>().having(
  (outer) => outer.contains(inner.topLeft) && outer.contains(inner.bottomRight),
  'contains the rectangle $inner',
  isTrue,
);
