import 'package:flutter/foundation.dart';

final _inviteTokenPattern = RegExp(r'^[A-Za-z0-9_-]{16,64}$');

/// What Telegram hands a Mini App in the URL fragment when it opens the page.
@immutable
class TelegramLaunch {
  const TelegramLaunch({required this.initData, required this.inviteToken});

  /// The signed init data string; only the server can verify it.
  final String initData;

  /// The invite token passed as the `startapp` parameter, if any.
  final String? inviteToken;

  /// Null when the page was not opened by Telegram.
  static TelegramLaunch? from(Uri uri) {
    if (!uri.hasFragment || uri.fragment.isEmpty) {
      return null;
    }
    final Map<String, String> params;
    try {
      params = Uri.splitQueryString(uri.fragment);
    } on FormatException {
      return null;
    }
    final initData = params['tgWebAppData'];
    if (initData == null || initData.isEmpty) {
      return null;
    }
    final start = params['tgWebAppStartParam'];
    return TelegramLaunch(
      initData: initData,
      inviteToken: start != null && _inviteTokenPattern.hasMatch(start)
          ? start
          : null,
    );
  }
}
