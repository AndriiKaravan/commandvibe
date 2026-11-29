import 'package:commandvibe/core/analytics/app_analytics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Port implements AnalyticsPort {
  final collection = <bool>[];
  final events = <String>[];

  @override
  Future<void> setCollection(bool enabled) async => collection.add(enabled);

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

    Future<AppAnalytics> load() async =>
        AppAnalytics.load(port, await SharedPreferences.getInstance());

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
  });
}
