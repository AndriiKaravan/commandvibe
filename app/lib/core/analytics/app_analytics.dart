import 'dart:async';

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

  /// Sets the `role` user property; null clears it.
  Future<void> setRole(String? role);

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
  Future<void> setRole(String? role) =>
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

  /// Marks a yes given to wording that names the advertising ID.
  static const _scopeKey = 'analytics_consent_scope';

  /// Reads the saved choice and sets collection to match; call once at start.
  factory AppAnalytics.load(
    AnalyticsPort port,
    SharedPreferences prefs, {
    bool isWeb = kIsWeb,
    bool? adsMeasurement,
  }) {
    // Only the Android app measures ads: iOS would need ATT, and the web stays cookieless.
    final ads =
        adsMeasurement ??
        (!isWeb && defaultTargetPlatform == TargetPlatform.android);
    final choice = switch (prefs.getString(_key)) {
      // A yes to the older wording never covered the advertising ID, so it is asked again.
      'granted' when ads && prefs.getString(_scopeKey) != 'ads' =>
        AnalyticsChoice.unknown,
      'granted' => AnalyticsChoice.granted,
      'denied' => AnalyticsChoice.denied,
      _ => AnalyticsChoice.unknown,
    };
    final analytics = AppAnalytics._(port, prefs, choice, isWeb, ads);
    analytics._applying = analytics._applyNow();
    return analytics;
  }

  final AnalyticsPort _port;
  final SharedPreferences _prefs;
  AnalyticsChoice _choice;
  final bool _isWeb;
  final bool _adsMeasurement;
  bool _enabledOnce = false;

  AnalyticsChoice get choice => _choice;

  /// Whether consent here also covers the advertising ID, so the wording has to say so.
  bool get measuresAds => _adsMeasurement;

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
    final role = _remember(event.role);
    if (_choice != AnalyticsChoice.granted) {
      return;
    }
    // A yes given a moment ago may still be switching collection and ad signals on.
    await _applying;
    if (role != null) {
      await _safely(() => _port.setRole(role));
    }
    await _safely(() => _port.log(event.name));
  }

  /// Saves [role] (kept on the device until consent) and returns the role to report.
  ///
  /// An organizer stays one after joining someone else's group: the organizer is who ads look for.
  String? _remember(String? role) {
    if (role == null || _prefs.getString(_roleKey) == 'organizer') {
      return null;
    }
    unawaited(_prefs.setString(_roleKey, role));
    return role;
  }

  Future<void> _choose(AnalyticsChoice choice) async {
    _choice = choice;
    // Queued before any await, so an event logged meanwhile waits for it.
    final applied = _apply();
    await _prefs.setString(_key, choice.name);
    if (_adsMeasurement) {
      await _prefs.setString(_scopeKey, 'ads');
    }
    await applied;
    notifyListeners();
  }

  Future<void> _applying = Future<void>.value();

  /// Runs one apply at a time: the one from start-up must not finish after a later choice.
  Future<void> _apply() =>
      _applying = _applying.catchError((Object _) {}).then((_) => _applyNow());

  Future<void> _applyNow() async {
    final granted = _choice == AnalyticsChoice.granted;
    // On the web even switching collection off loads the analytics SDK, which contacts Google.
    if (_isWeb && !granted && !_enabledOnce) {
      return;
    }
    _enabledOnce = _enabledOnce || granted;
    final ads = granted && _adsMeasurement;
    final role = _prefs.getString(_roleKey);
    // Each call stands alone, so one failing never leaves ad signals granted after a decline.
    // On consent the ad signals go first, so the first events already carry them.
    if (granted) {
      await _safely(() => _port.setAdsMeasurement(ads));
      await _safely(() => _port.setCollection(true));
      if (role != null) {
        await _safely(() => _port.setRole(role));
      }
    } else {
      // The property is cleared while collection is still on, or the SDK would drop the change.
      if (_enabledOnce) {
        await _safely(() => _port.setRole(null));
      }
      await _safely(() => _port.setCollection(false));
      await _safely(() => _port.setAdsMeasurement(false));
    }
  }

  Future<void> _safely(Future<void> Function() call) async {
    try {
      await call();
    } on Object {
      // Analytics must never break what the person is doing, nor run before Firebase starts.
    }
  }
}
