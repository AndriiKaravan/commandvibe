import 'package:commandvibe/core/analytics/app_analytics.dart';
import 'package:commandvibe/core/api/api_exception.dart';
import 'package:flutter/foundation.dart';

/// "Delete my data": the server erases the member's content, then this device signs out.
class MyDataViewModel extends ChangeNotifier {
  MyDataViewModel({
    required Future<void> Function() deleteOnServer,
    required Future<void> Function() endSession,
    required AppAnalytics analytics,
  }) : _deleteOnServer = deleteOnServer,
       _endSession = endSession,
       _analytics = analytics;

  final Future<void> Function() _deleteOnServer;
  final Future<void> Function() _endSession;
  final AppAnalytics _analytics;

  bool _working = false;
  bool _failed = false;

  bool get working => _working;

  /// True when the last attempt did not reach the server.
  bool get failed => _failed;

  /// True once the data is gone and the device is signed out.
  Future<bool> delete() async {
    if (_working) {
      return false;
    }
    _working = true;
    _failed = false;
    notifyListeners();
    try {
      await _deleteOnServer();
      // Anonymous count only; it goes before the session ends.
      await _analytics.log(AnalyticsEvent.dataDeleted);
      try {
        await _endSession();
      } on Object {
        // The data is gone; a local storage hiccup must not look like a failed deletion.
      }
      return true;
    } on ApiException {
      _failed = true;
    } on NetworkException {
      _failed = true;
    } finally {
      _working = false;
      notifyListeners();
    }
    return false;
  }
}
