import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The only events the app reports. They carry no parameters: no names, texts, photos or ids.
enum AnalyticsEvent {
  joinGroup('join_group'),
  photoSubmitted('photo_submitted'),
  likeGiven('like_given'),
  commentAdded('comment_added'),
  pushEnabled('push_enabled'),
  dataDeleted('data_deleted');

  const AnalyticsEvent(this.name);

  final String name;
}

abstract interface class AnalyticsPort {
  Future<void> setCollection(bool enabled);

  Future<void> log(String name);
}

class FirebaseAnalyticsPort implements AnalyticsPort {
  const FirebaseAnalyticsPort();

  @override
  Future<void> setCollection(bool enabled) =>
      FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(enabled);

  @override
  Future<void> log(String name) =>
      FirebaseAnalytics.instance.logEvent(name: name);
}

enum AnalyticsChoice { unknown, granted, denied }

/// Analytics behind the person's consent: off until they accept, and off again if they decline.
class AppAnalytics extends ChangeNotifier {
  AppAnalytics._(this._port, this._prefs, this._choice, this._isWeb);

  static const _key = 'analytics_consent';

  /// Reads the saved choice and sets collection to match; call once at start.
  factory AppAnalytics.load(
    AnalyticsPort port,
    SharedPreferences prefs, {
    bool isWeb = kIsWeb,
  }) {
    final choice = switch (prefs.getString(_key)) {
      'granted' => AnalyticsChoice.granted,
      'denied' => AnalyticsChoice.denied,
      _ => AnalyticsChoice.unknown,
    };
    final analytics = AppAnalytics._(port, prefs, choice, isWeb);
    analytics._apply();
    return analytics;
  }

  final AnalyticsPort _port;
  final SharedPreferences _prefs;
  AnalyticsChoice _choice;
  final bool _isWeb;
  bool _enabledOnce = false;

  AnalyticsChoice get choice => _choice;

  Future<void> grant() => _choose(AnalyticsChoice.granted);

  Future<void> deny() => _choose(AnalyticsChoice.denied);

  Future<void> log(AnalyticsEvent event) async {
    if (_choice != AnalyticsChoice.granted) {
      return;
    }
    try {
      await _port.log(event.name);
    } on Object {
      // Analytics must never break what the person is doing.
    }
  }

  Future<void> _choose(AnalyticsChoice choice) async {
    _choice = choice;
    await _prefs.setString(_key, choice.name);
    await _apply();
    notifyListeners();
  }

  Future<void> _apply() async {
    final granted = _choice == AnalyticsChoice.granted;
    // On the web even switching collection off loads the analytics SDK, which contacts Google.
    if (_isWeb && !granted && !_enabledOnce) {
      return;
    }
    _enabledOnce = _enabledOnce || granted;
    try {
      await _port.setCollection(granted);
    } on Object {
      // Not available on this platform or before Firebase starts.
    }
  }
}
