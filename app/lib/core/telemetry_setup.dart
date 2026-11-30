import 'dart:async';

import 'package:commandvibe/core/analytics/app_analytics.dart';
import 'package:ks_core/ks_core.dart';

/// Telemetry as ks_core sets it up: Crashlytics on apps, a console sink with error hooks on the web.
Future<void> setUpTelemetry({required String appVersion}) =>
    Telemetry.install(appVersion: appVersion);

/// The web crash sink once analytics is known: each kind of error counts once as a bare
/// `app_exception`, and only with the person's consent ([AppAnalytics.log] checks it).
///
/// The app's events carry no parameters, so the type and place ks_core offers stay in the console.
WebCrashSink webCrashSinkFor(AppAnalytics analytics) => WebCrashSink(
  report: (_) => unawaited(analytics.log(AnalyticsEvent.appException)),
);
