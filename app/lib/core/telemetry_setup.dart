import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:ks_core/ks_core.dart';

/// Crash sink for the web: Crashlytics has no web implementation, so errors go to the console and,
/// with the person's analytics consent, count as an `app_exception` event (no detail of the error).
///
/// Temporary until ks_core gains web support (hub task ks_core/2026-11-26-web-support).
class ConsoleCrashSink implements CrashSink {
  const ConsoleCrashSink({this.report});

  /// Counts the error elsewhere; it gets nothing about the error, so nothing personal can leak.
  final VoidCallback? report;

  @override
  void log(String message) => developer.log(message, name: 'crash');

  @override
  void recordError(
    Object error,
    StackTrace stack, {
    String? reason,
    bool fatal = false,
  }) {
    developer.log(
      reason ?? 'error',
      name: 'crash',
      error: error,
      stackTrace: stack,
      level: fatal ? 1200 : 1000,
    );
    report?.call();
  }

  @override
  void setCustomKey(String key, Object value) {}
}

/// On the web nothing catches framework and uncaught errors by default; send them to [crashSink].
void installWebErrorHooks() {
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    crashSink.recordError(
      details.exception,
      details.stack ?? StackTrace.empty,
      reason: 'flutter',
    );
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    crashSink.recordError(error, stack, reason: 'uncaught', fatal: true);
    return true;
  };
}

/// Telemetry as ks_core intends on apps; console and the consent-bound event on the web.
Future<void> setUpTelemetry({required String appVersion}) async {
  if (kIsWeb) {
    crashSink = const ConsoleCrashSink();
    installWebErrorHooks();
    return;
  }
  await Telemetry.install(appVersion: appVersion);
}
