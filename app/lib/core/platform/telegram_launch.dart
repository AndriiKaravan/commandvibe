import 'package:commandvibe/core/platform/url_fragment.dart';
import 'dart:convert';

import 'package:commandvibe/core/theme/telegram_theme.dart';
import 'package:flutter/foundation.dart';

final _inviteTokenPattern = RegExp(r'^[A-Za-z0-9_-]{16,64}$');

/// What Telegram hands a Mini App in the URL fragment when it opens the page.
@immutable
class TelegramLaunch {
  const TelegramLaunch({
    required this.initData,
    required this.inviteToken,
    this.theme,
  });

  /// The signed init data string; only the server can verify it.
  final String initData;

  /// The invite token passed as the `startapp` parameter, if any.
  final String? inviteToken;

  /// Telegram's colours, so the Mini App matches the chat app; null when absent or broken.
  final TelegramColors? theme;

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
      theme: _themeOf(params['tgWebAppThemeParams']),
      initData: initData,
      inviteToken: start != null && _inviteTokenPattern.hasMatch(start)
          ? start
          : null,
    );
  }
}

TelegramColors? _themeOf(String? raw) {
  if (raw == null) {
    return null;
  }
  try {
    final decoded = jsonDecode(raw);
    return decoded is Map<String, dynamic>
        ? TelegramColors.fromParams(decoded)
        : null;
  } on FormatException {
    return null;
  }
}

/// Reads the Telegram launch once per page load and then removes it from the address bar.
///
/// The init data is a signed credential; left in the fragment it would travel in copied links.
class TelegramLaunchReader {
  TelegramLaunchReader({
    required Uri Function() base,
    required void Function() clearFragment,
  }) : _base = base,
       _clearFragment = clearFragment;

  final Uri Function() _base;
  final void Function() _clearFragment;
  bool _read = false;
  TelegramLaunch? _launch;

  TelegramLaunch? get launch {
    if (!_read) {
      _read = true;
      _launch = TelegramLaunch.from(_base());
      if (_launch != null) {
        _clearFragment();
      }
    }
    return _launch;
  }
}

/// The launch of this page load, shared by everything that needs it.
final TelegramLaunchReader pageTelegramLaunch = TelegramLaunchReader(
  base: () => Uri.base,
  clearFragment: clearUrlFragment,
);
