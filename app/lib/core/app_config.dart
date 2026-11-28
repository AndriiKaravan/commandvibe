import 'package:firebase_core/firebase_core.dart';

/// Build-time settings: `--dart-define=API=https://…`.
abstract final class AppConfig {
  static const apiBase = String.fromEnvironment(
    'API',
    defaultValue: 'http://localhost:3000',
  );

  static Uri get apiUri => Uri.parse(apiBase);

  /// Public policy pages (owned by the sitelanding project) and the version of the consent text.
  static Uri privacyUri(String languageCode) =>
      _policyUri(languageCode, 'privacy');

  static Uri termsUri(String languageCode) => _policyUri(languageCode, 'terms');

  // The Ukrainian pages are the site default; every other language reads the English ones.
  static Uri _policyUri(String languageCode, String page) {
    final prefix = languageCode == 'uk' ? '' : '/en';
    return Uri.parse('https://karavanstudio.dev$prefix/commandvibe/$page/');
  }

  static const consentVersion = '2026-12';

  /// Public Web Push key of `commandvibe-ks` (Firebase → Cloud Messaging → Web Push certificates).
  /// Not a secret; `--dart-define=VAPID_KEY=` with an empty value turns web push off.
  static const _vapid = String.fromEnvironment(
    'VAPID_KEY',
    defaultValue:
        'BO0JnDd-zyVnDuAZka5UzowlBwb8Hu5U84sBVKu-tSng6_RC80T92kLwKC9ebGW03bQHRpXBoKi0oM7hA-ajkjE',
  );

  static String? get vapidKey => _vapid.isEmpty ? null : _vapid;

  /// Socket endpoint of the same server.
  static Uri get realtimeUri => apiUri.replace(
    scheme: apiUri.scheme == 'https' ? 'wss' : 'ws',
    path: '/ws',
  );

  /// Non-secret web config of the `commandvibe-ks` Firebase project.
  ///
  /// Sign-in runs through the page's own Hosting domain: browsers that block
  /// third-party storage break redirect sign-in when authDomain differs (day-1 spike).
  static FirebaseOptions webFirebaseOptions(Uri page) => FirebaseOptions(
    apiKey: 'AIzaSyDOmyJ7nQnR4c9uYRAFi24etu0yqWUteJs',
    appId: '1:889388170734:web:d0ee567d6dd598c4cce2ff',
    messagingSenderId: '889388170734',
    projectId: 'commandvibe-ks',
    authDomain: page.host == 'localhost'
        ? 'commandvibe-ks.firebaseapp.com'
        : page.host,
    storageBucket: 'commandvibe-ks.firebasestorage.app',
    measurementId: 'G-BM41X8YZP7',
  );
}
