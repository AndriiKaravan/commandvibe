import 'package:commandvibe/core/analytics/app_analytics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Port implements AnalyticsPort {
  final collection = <bool>[];
  final ads = <bool>[];
  final roles = <String>[];
  final events = <String>[];

  @override
  Future<void> setCollection(bool enabled) async => collection.add(enabled);

  @override
  Future<void> setAdsMeasurement(bool granted) async => ads.add(granted);

  @override
  Future<void> setRole(String role) async => roles.add(role);

  @override
  Future<void> log(String name) async => events.add(name);
}

void main() {
  group('AppAnalytics', () {
    late _Port port;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      port = _Port();
    });

    Future<AppAnalytics> load({bool adsMeasurement = false}) async =>
        AppAnalytics.load(
          port,
          await SharedPreferences.getInstance(),
          adsMeasurement: adsMeasurement,
        );

    test(
      'should collect nothing and keep collection off until the person chooses',
      () async {
        final analytics = await load();
        await analytics.log(AnalyticsEvent.joinGroup);

        expect(analytics.choice, AnalyticsChoice.unknown);
        expect(port.events, isEmpty);
        expect(port.collection, [false]);
      },
    );

    test(
      'should start collecting once accepted and send events by name only',
      () async {
        final analytics = await load();
        await analytics.grant();
        await analytics.log(AnalyticsEvent.photoSubmitted);

        expect(analytics.choice, AnalyticsChoice.granted);
        expect(port.collection.last, isTrue);
        expect(port.events, ['photo_submitted']);
      },
    );

    test('should stop collecting and stay quiet after a decline', () async {
      final analytics = await load();
      await analytics.grant();
      await analytics.deny();
      await analytics.log(AnalyticsEvent.likeGiven);

      expect(analytics.choice, AnalyticsChoice.denied);
      expect(port.collection.last, isFalse);
      expect(port.events, isEmpty);
    });

    test('should remember the choice after a restart', () async {
      await (await load()).grant();
      final restarted = _Port();
      final again = AppAnalytics.load(
        restarted,
        await SharedPreferences.getInstance(),
      );

      expect(again.choice, AnalyticsChoice.granted);
      expect(restarted.collection, [true]);
    });

    test('should name only events that carry no personal data', () {
      expect(AnalyticsEvent.values.map((e) => e.name).toSet(), {
        'join_group',
        'photo_submitted',
        'like_given',
        'comment_added',
        'push_enabled',
        'data_deleted',
        'group_created',
        'invite_shared',
        'streak_3_days',
        'nudge_sent',
        'reminder_opened',
        'app_exception',
      });
    });

    test(
      'should not touch the analytics SDK on the web before the person agrees',
      () async {
        final analytics = AppAnalytics.load(
          port,
          await SharedPreferences.getInstance(),
          isWeb: true,
        );
        expect(port.collection, isEmpty);

        await analytics.grant();
        await analytics.deny();
        expect(port.collection, [true, false]);
      },
    );

    test(
      'should not touch the SDK on the web for someone who already declined',
      () async {
        SharedPreferences.setMockInitialValues({'analytics_consent': 'denied'});
        AppAnalytics.load(
          port,
          await SharedPreferences.getInstance(),
          isWeb: true,
        );

        expect(port.collection, isEmpty);
      },
    );

    test('should log a milestone once per key, across launches', () async {
      final analytics = await load();
      await analytics.grant();
      await analytics.logOnce(AnalyticsEvent.streak3Days, 'g1');
      await analytics.logOnce(AnalyticsEvent.streak3Days, 'g1');
      await (await load()).logOnce(AnalyticsEvent.streak3Days, 'g1');
      await analytics.logOnce(AnalyticsEvent.streak3Days, 'g2');

      expect(port.events, ['streak_3_days', 'streak_3_days']);
    });

    test(
      'should allow ad measurement only after consent, and take it back on a decline',
      () async {
        final analytics = await load(adsMeasurement: true);
        await pumpEventQueue();
        expect(port.ads, [false]);

        await analytics.grant();
        expect(port.ads.last, isTrue);

        await analytics.deny();
        expect(port.ads.last, isFalse);
      },
    );

    test('should never allow ad measurement where it is not offered', () async {
      final analytics = await load();
      await analytics.grant();

      expect(port.ads, everyElement(isFalse));
    });

    test('should record the role with the event that reveals it', () async {
      final analytics = await load();
      await analytics.grant();
      await analytics.log(AnalyticsEvent.groupCreated);
      await analytics.log(AnalyticsEvent.likeGiven);
      await analytics.log(AnalyticsEvent.joinGroup);

      expect(port.roles, ['organizer', 'participant']);
    });

    test(
      'should send no role before consent, and send the last one once accepted',
      () async {
        final analytics = await load();
        await analytics.log(AnalyticsEvent.groupCreated);
        expect(port.roles, isEmpty);

        await analytics.grant();
        expect(port.roles, ['organizer']);
      },
    );
  });
}
