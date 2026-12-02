import 'package:commandvibe/core/platform/link_opener.dart';
import 'package:commandvibe/core/push/push_gateway.dart';
import 'package:commandvibe/core/push/push_gateway_testing.dart';
import 'package:commandvibe/features/notifications/data/notifications_models.dart';
import 'package:commandvibe/features/notifications/data/notifications_repository.dart';
import 'package:commandvibe/features/profile/notification_settings_card.dart';
import 'package:commandvibe/features/profile/notification_settings_view_model.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _Opener implements LinkOpener {
  _Opener({this.result = true});

  final bool result;
  final opened = <Uri>[];

  @override
  Future<bool> open(Uri uri) async {
    opened.add(uri);
    return result;
  }
}

class _Repository implements NotificationsRepository {
  _Repository({this.playing = true});

  final bool playing;
  bool? lastTasks;
  bool linked = false;

  @override
  Future<NotificationSettings> loadSettings(String groupId) async =>
      NotificationSettings(
        tasks: true,
        social: true,
        playing: playing,
        telegramLinked: linked,
      );

  @override
  Future<Uri> linkTelegram(String groupId) async =>
      Uri.parse('https://t.me/CommandVibe_bot?start=d_x');

  @override
  Future<void> saveSettings(String groupId, {bool? tasks, bool? social}) async {
    lastTasks = tasks ?? lastTasks;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

Future<NotificationSettingsViewModel> _pump(
  WidgetTester tester, {
  required _Repository repository,
  required FakePushService push,
  LinkOpener? opener,
}) async {
  final model = NotificationSettingsViewModel(
    repository,
    push,
    groupId: 'g1',
    syncToken: () async {},
  );
  await model.load();
  addTearDown(model.dispose);
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('uk'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: NotificationSettingsCard(model: model, opener: opener),
      ),
    ),
  );
  return model;
}

void main() {
  group('NotificationSettingsCard', () {
    testWidgets('should offer to turn push on and then show it on', (
      tester,
    ) async {
      final push = FakePushService();
      await _pump(tester, repository: _Repository(), push: push);

      await tester.tap(find.byKey(const Key('enable-push')));
      await tester.pump();

      expect(find.text('Пуші на цьому пристрої увімкнено'), findsOneWidget);
      expect(find.byKey(const Key('enable-push')), findsNothing);
    });

    testWidgets('should open the bot from the Telegram button', (tester) async {
      final opener = _Opener();
      final model = await _pump(
        tester,
        repository: _Repository(),
        push: FakePushService(),
        opener: opener,
      );

      await tester.tap(find.byKey(const Key('telegram-dm-on')));
      await tester.pump();

      expect(opener.opened.single.host, 't.me');

      // The link watcher waits between its reads; let it see the model is gone.
      model.dispose();
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('should say so when the bot link could not be opened', (
      tester,
    ) async {
      await _pump(
        tester,
        repository: _Repository(),
        push: FakePushService(),
        opener: _Opener(result: false),
      );

      await tester.tap(find.byKey(const Key('telegram-dm-on')));
      await tester.pump();

      expect(find.byType(SnackBar), findsOneWidget);
    });

    testWidgets('should send a switch the person flips', (tester) async {
      final repository = _Repository();
      await _pump(tester, repository: repository, push: FakePushService());

      await tester.tap(find.byKey(const Key('notify-tasks')));
      await tester.pump();

      expect(repository.lastTasks, isFalse);
    });

    testWidgets(
      'should tell an iPhone browser user to add the game to the home screen',
      (tester) async {
        final push = FakePushService()
          ..supportValue = PushSupport.needsHomeScreen;
        await _pump(tester, repository: _Repository(), push: push);

        expect(find.textContaining('головний екран'), findsOneWidget);
        expect(find.byKey(const Key('enable-push')), findsNothing);
      },
    );

    testWidgets('should say how to unblock notifications', (tester) async {
      final push = FakePushService()..permissionValue = PushPermission.denied;
      await _pump(tester, repository: _Repository(), push: push);

      expect(find.textContaining('заблоковано'), findsOneWidget);
    });

    testWidgets('should show no switches to an organizer who does not play', (
      tester,
    ) async {
      await _pump(
        tester,
        repository: _Repository(playing: false),
        push: FakePushService(),
      );

      expect(find.byKey(const Key('notify-tasks')), findsNothing);
      expect(find.byKey(const Key('notify-social')), findsNothing);
      expect(find.byKey(const Key('enable-push')), findsOneWidget);
    });
  });
}
