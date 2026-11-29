import 'package:commandvibe/core/telemetry_setup.dart';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ks_core/ks_core.dart';

class _Sink implements CrashSink {
  final errors = <(Object, bool)>[];

  @override
  void log(String message) {}

  @override
  void recordError(
    Object error,
    StackTrace stack, {
    String? reason,
    bool fatal = false,
  }) => errors.add((error, fatal));

  @override
  void setCustomKey(String key, Object value) {}
}

void main() {
  group('ConsoleCrashSink', () {
    test('should report every recorded error, without any detail of it', () {
      var reports = 0;
      ConsoleCrashSink(
        report: () => reports++,
      ).recordError(StateError('x'), StackTrace.empty);
      expect(reports, 1);
    });
  });

  group('installWebErrorHooks', () {
    late FlutterExceptionHandler? flutterBefore;
    late ErrorCallback? platformBefore;
    late CrashSink sinkBefore;

    setUp(() {
      flutterBefore = FlutterError.onError;
      platformBefore = PlatformDispatcher.instance.onError;
      sinkBefore = crashSink;
    });

    tearDown(() {
      FlutterError.onError = flutterBefore;
      PlatformDispatcher.instance.onError = platformBefore;
      crashSink = sinkBefore;
    });

    test(
      'should pass framework and uncaught errors to the crash sink, uncaught ones as fatal',
      () {
        final sink = _Sink();
        crashSink = sink;
        installWebErrorHooks();

        FlutterError.onError!(
          FlutterErrorDetails(exception: StateError('build')),
        );
        final handled = PlatformDispatcher.instance.onError!(
          ArgumentError('async'),
          StackTrace.empty,
        );

        expect(handled, isTrue);
        expect(sink.errors.map((entry) => entry.$2), [false, true]);
      },
    );
  });
}
