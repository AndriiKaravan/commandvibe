import 'package:commandvibe/core/analytics/app_analytics.dart';
import 'package:commandvibe/core/api/api_exception.dart';
import 'package:commandvibe/features/profile/my_data_view_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Port implements AnalyticsPort {
  final events = <String>[];

  @override
  Future<void> setCollection(bool enabled) async {}

  @override
  Future<void> setAdsMeasurement(bool granted) async {}

  @override
  Future<void> setRole(String? role) async {}

  @override
  Future<void> log(String name) async => events.add(name);
}

void main() {
  group('MyDataViewModel', () {
    late _Port port;
    late AppAnalytics analytics;
    late List<String> calls;
    late Object? failWith;
    late MyDataViewModel model;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      port = _Port();
      analytics = AppAnalytics.load(
        port,
        await SharedPreferences.getInstance(),
      );
      calls = [];
      failWith = null;
      model = MyDataViewModel(
        deleteOnServer: () async {
          calls.add('delete');
          if (failWith != null) throw failWith!;
        },
        endSession: () async => calls.add('signed-out'),
        analytics: analytics,
      );
    });

    test('should delete on the server, then end the session', () async {
      final done = await model.delete();

      expect(done, isTrue);
      expect(calls, ['delete', 'signed-out']);
    });

    test(
      'should report the deletion to analytics only when the person agreed to it',
      () async {
        await model.delete();
        expect(port.events, isEmpty);

        await analytics.grant();
        await model.delete();
        expect(port.events, ['data_deleted']);
      },
    );

    test(
      'should keep the session and tell the person when the server refuses',
      () async {
        failWith = NetworkException('offline');
        final done = await model.delete();

        expect(done, isFalse);
        expect(model.failed, isTrue);
        expect(calls, ['delete']);
        expect(port.events, isEmpty);
      },
    );

    test('should not run twice at once', () async {
      final first = model.delete();
      final second = await model.delete();
      await first;

      expect(second, isFalse);
      expect(calls.where((c) => c == 'delete'), hasLength(1));
    });

    test(
      'should still report success when only ending the local session fails',
      () async {
        model = MyDataViewModel(
          deleteOnServer: () async => calls.add('delete'),
          endSession: () async => throw StateError('storage'),
          analytics: analytics,
        );

        expect(await model.delete(), isTrue);
      },
    );
  });
}
