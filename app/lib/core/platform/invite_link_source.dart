import 'package:commandvibe/core/platform/invite_link_source_io.dart'
    if (dart.library.js_interop) 'package:commandvibe/core/platform/invite_link_source_web.dart';

final _tokenPattern = RegExp(r'^[A-Za-z0-9_-]{16,64}$');

bool _isOurHost(String host) =>
    host == 'commandvibe.karavanstudio.dev' ||
    host == 'localhost' ||
    host == '127.0.0.1' ||
    host == 'commandvibe-ks.web.app' ||
    (host.startsWith('commandvibe-ks--') && host.endsWith('.web.app'));

/// Invite token of `/join?t=<token>` (web) or `/j/<token>` (App/Universal Link), or null.
String? inviteTokenFrom(Uri uri) {
  if (!_isOurHost(uri.host)) {
    return null;
  }
  final segments = uri.pathSegments;
  final token = switch (segments) {
    ['join'] => uri.queryParameters['t'],
    ['j', final value] => value,
    _ => null,
  };
  return token != null && _tokenPattern.hasMatch(token) ? token : null;
}

/// What a person typed or pasted: a bare code, our invite link or the bot's `startapp` link.
String? inviteTokenFromInput(String raw) {
  final text = raw.trim();
  if (_tokenPattern.hasMatch(text)) {
    return text;
  }
  final uri = Uri.tryParse(text);
  if (uri == null) {
    return null;
  }
  final start = uri.queryParameters['startapp'];
  if (uri.host == 't.me' && start != null && _tokenPattern.hasMatch(start)) {
    return start;
  }
  return inviteTokenFrom(uri);
}

/// Invite links that open the app: the one it started with and later ones.
abstract interface class InviteLinkSource {
  factory InviteLinkSource.platform() => createPlatformInviteLinkSource();

  Future<String?> initialToken();

  Stream<String> get tokens;
}
