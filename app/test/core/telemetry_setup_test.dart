import 'package:commandvibe/core/analytics/app_analytics.dart';
import 'package:commandvibe/core/telemetry_setup.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Port implements AnalyticsPort {
  final logged = <String>[];

  @override
  Future<void> log(String name) async => logged.add(name);

  @override
  Future<void> setCollection(bool enabled) async {}

  @override
  Future<void> setAdsMeasurement(bool granted) async {}

  @override
  Future<void> setRole(String? role) async {}
}

void main() {
  group('webCrashSinkFor', () {
    Future<(AppAnalytics, _Port)> analytics({required bool granted}) async {
      SharedPreferences.setMockInitialValues({});
      final port = _Port();
      final analytics = AppAnalytics.load(
        port,
        await SharedPreferences.getInstance(),
        isWeb: true,
      );
      await (granted ? analytics.grant() : analytics.deny());
      return (analytics, port);
    }

    test(
      'should count each kind of error once, as a bare app_exception',
      () async {
        final (consented, port) = await analytics(granted: true);
        webCrashSinkFor(consented)
          ..recordError(StateError('a'), StackTrace.empty, reason: 'flutter')
          ..recordError(StateError('b'), StackTrace.empty, reason: 'flutter')
          ..recordError(
            ArgumentError('c'),
            StackTrace.empty,
            reason: 'flutter',
          );
        await pumpEventQueue();

        expect(port.logged, ['app_exception', 'app_exception']);
      },
    );

    test('should send nothing without consent', () async {
      final (declined, port) = await analytics(granted: false);
      webCrashSinkFor(
        declined,
      ).recordError(StateError('a'), StackTrace.empty, reason: 'uncaught');
      await pumpEventQueue();

      expect(port.logged, isEmpty);
    });
  });
}
