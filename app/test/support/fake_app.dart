import 'dart:convert';

import 'package:commandvibe/core/analytics/app_analytics.dart';
import 'package:commandvibe/core/api/api_client.dart';
import 'package:commandvibe/core/platform/invite_link_source.dart';
import 'package:commandvibe/core/platform/observed_session_store.dart';
import 'package:commandvibe/core/platform/organizer_sign_in.dart';
import 'package:commandvibe/core/platform/photo_source.dart';
import 'package:commandvibe/core/platform/session_store.dart';
import 'package:commandvibe/core/push/app_push.dart';
import 'package:commandvibe/core/push/push_gateway_testing.dart';
import 'package:commandvibe/core/realtime/group_live.dart';
import 'package:commandvibe/core/services_scope.dart';
import 'package:commandvibe/core/theme/app_theme.dart';
import 'package:commandvibe/features/groups/ui/group_home_view_model.dart';
import 'package:commandvibe/features/notifications/data/notifications_models.dart';
import 'package:commandvibe/features/progress/data/progress_models.dart';
import 'package:commandvibe/features/standings/data/standings_models.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ks_core/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MemorySessions implements SessionStore {
  StoredSession? session;

  @override
  Future<StoredSession?> read() async => session;

  @override
  Future<void> write(StoredSession value) async => session = value;

  @override
  Future<void> clear() async => session = null;
}

class _NoLinks implements InviteLinkSource {
  @override
  Future<String?> initialToken() async => null;

  @override
  Stream<String> get tokens => const Stream.empty();
}

class _NoPhotos implements PhotoSource {
  @override
  Future<PickedPhoto?> pick(PhotoOrigin origin) async => null;
}

class _NoSignIn implements OrganizerSignIn {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _Port implements AnalyticsPort {
  @override
  Future<void> setCollection(bool enabled) async {}

  @override
  Future<void> setAdsMeasurement(bool granted) async {}

  @override
  Future<void> setRole(String? role) async {}

  @override
  Future<void> log(String name) async {}
}

/// What the app's own server would answer: a [Request] in, a JSON [Response] out. Every call is kept, so a test can
/// say what was sent and in which order.
class FakeBackend {
  FakeBackend(this.routes);

  /// `'GET /groups/g1'` → what to answer; a function sees the request and may change the state the next read shows.
  final Map<String, Object? Function(http.Request request)> routes;

  final List<String> calls = [];

  Future<http.Response> handle(http.Request request) async {
    final key = '${request.method} ${request.url.path}';
    calls.add(key);
    final route = routes[key];
    if (route == null) {
      return http.Response(
        jsonEncode({'error': 'not_found'}),
        404,
        headers: {'content-type': 'application/json'},
      );
    }
    final body = route(request);
    return http.Response(
      body == null ? '' : jsonEncode(body),
      body == null ? 204 : 200,
      headers: {'content-type': 'application/json'},
    );
  }
}

/// The app's services over [backend] instead of the network; the person is signed in as a member or an organizer.
Future<AppServices> fakeServices(
  FakeBackend backend, {
  bool organizer = false,
  String groupId = 'g1',
}) async {
  SharedPreferences.setMockInitialValues({});
  final sessions = ObservedSessionStore(
    _MemorySessions()
      ..session = StoredSession(
        accessToken: 'a.b.c',
        refreshToken: 'r',
        // Far in the future: no refresh is attempted.
        expiresAt: 4102444800,
        kind: organizer ? 'organizer' : 'member',
        groupId: groupId,
      ),
  );
  final api = ApiClient(
    baseUri: Uri.parse('http://fake.test'),
    sessionStore: sessions,
    client: MockClient(backend.handle),
  );
  return AppServices(
    sessions: sessions,
    api: api,
    realtime: FakeRealtimeClient(),
    inviteLinks: _NoLinks(),
    photos: _NoPhotos(),
    organizerSignIn: _NoSignIn(),
    push: AppPush(
      service: FakePushService(),
      client: MockClient(backend.handle),
      endpoint: Uri.parse('http://fake.test/me/push-token'),
      sessions: sessions,
    ),
    analytics: AppAnalytics.load(
      _Port(),
      await SharedPreferences.getInstance(),
    ),
  );
}

/// The loaders of one group over [services], as the group shell makes them.
GroupLive fakeGroupLive(
  AppServices services, {
  String groupId = 'g1',
  bool isOwner = false,
  GroupHomeViewModel? home,
  GameProgress? progress,
}) => GroupLive(
  services.realtime,
  groupId: groupId,
  loadProgress: () async =>
      progress ??
      GameProgress(
        days: const [],
        currentDay: null,
        serverTime: DateTime.utc(2026, 12, 3, 8),
      ),
  loadStandings: () async => const Standings(items: [], me: null),
  loadNotifications: () async => const NotificationsPage(items: [], unread: 0),
  loadGroup: () => services.groups.group(groupId),
  onRevoked: () {},
  isOwner: isOwner,
  home: home,
);

/// A page in the app's theme with the services and the group's loaders in scope.
Widget servicesApp(
  AppServices services,
  GroupLive live,
  Widget child, {
  Brightness brightness = Brightness.light,
}) => ServicesScope(
  services: services,
  child: MaterialApp(
    locale: const Locale('uk'),
    theme: brightness == Brightness.dark
        ? AppTheme.dark(blur: false)
        : AppTheme.light(blur: false),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: GroupLiveScope(
      live: live,
      child: Scaffold(body: child),
    ),
  ),
);

/// The group's JSON as the server gives it.
Map<String, Object?> groupJson({
  String id = 'g1',
  String name = 'Відділ продажу',
  String? deletionAt,
  String language = 'uk',
}) => {
  'id': id,
  'name': name,
  'ownerUid': 'o1',
  'status': 'active',
  'settings': {
    'likesCountOnly': false,
    'viewerNames': true,
    'language': language,
  },
  if (deletionAt != null) 'deletion': {'executeAt': deletionAt},
};

Map<String, Object?> memberJson(
  String id,
  String name, {
  bool pending = false,
  bool organizer = false,
}) => {
  'id': id,
  'displayName': name,
  'status': pending ? 'pending' : 'active',
  'isOrganizer': organizer,
};
