import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The only events the app reports. They carry no parameters: no names, texts, photos or ids.
enum AnalyticsEvent {
  joinGroup('join_group', role: 'participant'),
  photoSubmitted('photo_submitted'),
  likeGiven('like_given'),
  commentAdded('comment_added'),
  pushEnabled('push_enabled'),
  dataDeleted('data_deleted'),

  // Organizer funnel: create, share the link; players: join, first photo, three days in a row.
  groupCreated('group_created', role: 'organizer'),
  inviteShared('invite_shared'),
  streak3Days('streak_3_days'),
  nudgeSent('nudge_sent'),

  /// A reminder or nudge push brought the person back.
  reminderOpened('reminder_opened'),

  /// The web app hit an error; only that it happened, nothing about it.
  appException('app_exception');

  const AnalyticsEvent(this.name, {this.role});

  final String name;

  /// The `role` user property this event reveals, so ads can tell organizers from players.
  final String? role;
}

abstract interface class AnalyticsPort {
  Future<void> setCollection(bool enabled);

  /// Lets the advertising ID and ad conversion data be used; off means neither is collected.
  Future<void> setAdsMeasurement(bool granted);

  Future<void> setRole(String role);

  Future<void> log(String name);
}

class FirebaseAnalyticsPort implements AnalyticsPort {
  const FirebaseAnalyticsPort();

  @override
  Future<void> setCollection(bool enabled) =>
      FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(enabled);

  @override
  Future<void> setAdsMeasurement(bool granted) =>
      FirebaseAnalytics.instance.setConsent(
        adStorageConsentGranted: granted,
        adUserDataConsentGranted: granted,
        // Measuring which install became an organizer needs no remarketing.
        adPersonalizationSignalsConsentGranted: false,
      );

  @override
  Future<void> setRole(String role) =>
      FirebaseAnalytics.instance.setUserProperty(name: 'role', value: role);

  @override
  Future<void> log(String name) =>
      FirebaseAnalytics.instance.logEvent(name: name);
}

enum AnalyticsChoice { unknown, granted, denied }

/// Analytics behind the person's consent: off until they accept, and off again if they decline.
class AppAnalytics extends ChangeNotifier {
  AppAnalytics._(
    this._port,
    this._prefs,
    this._choice,
    this._isWeb,
    this._adsMeasurement,
  );

  static const _key = 'analytics_consent';
  static const _roleKey = 'analytics_role';

  /// Reads the saved choice and sets collection to match; call once at start.
  factory AppAnalytics.load(
    AnalyticsPort port,
    SharedPreferences prefs, {
    bool isWeb = kIsWeb,
    bool? adsMeasurement,
  }) {
    final choice = switch (prefs.getString(_key)) {
      'granted' => AnalyticsChoice.granted,
      'denied' => AnalyticsChoice.denied,
      _ => AnalyticsChoice.unknown,
    };
    final analytics = AppAnalytics._(
      port,
      prefs,
      choice,
      isWeb,
      // Only the Android app measures ads: iOS would need ATT, and the web stays cookieless.
      adsMeasurement ??
          (!kIsWeb && defaultTargetPlatform == TargetPlatform.android),
    );
    analytics._apply();
    return analytics;
  }

  final AnalyticsPort _port;
  final SharedPreferences _prefs;
  AnalyticsChoice _choice;
  final bool _isWeb;
  final bool _adsMeasurement;
  bool _enabledOnce = false;

  AnalyticsChoice get choice => _choice;

  Future<void> grant() => _choose(AnalyticsChoice.granted);

  Future<void> deny() => _choose(AnalyticsChoice.denied);

  /// Logs [event] the first time for [key] (say, a group); a milestone counts once per device.
  Future<void> logOnce(AnalyticsEvent event, String key) async {
    final flag = 'analytics_once_${event.name}_$key';
    if (_choice != AnalyticsChoice.granted || (_prefs.getBool(flag) ?? false)) {
      return;
    }
    await _prefs.setBool(flag, true);
    await log(event);
  }

  Future<void> log(AnalyticsEvent event) async {
    final role = event.role;
    if (role != null) {
      // Kept on the device until consent, then sent with it.
      await _prefs.setString(_roleKey, role);
    }
    if (_choice != AnalyticsChoice.granted) {
      return;
    }
    try {
      if (role != null) {
        await _port.setRole(role);
      }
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
      await _port.setAdsMeasurement(granted && _adsMeasurement);
      final role = _prefs.getString(_roleKey);
      if (granted && role != null) {
        await _port.setRole(role);
      }
    } on Object {
      // Not available on this platform or before Firebase starts.
    }
  }
}
