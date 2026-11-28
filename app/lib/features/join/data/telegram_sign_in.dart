import 'package:commandvibe/core/api/api_client.dart';
import 'package:commandvibe/core/api/api_exception.dart';
import 'package:commandvibe/core/platform/session_store.dart';
import 'package:commandvibe/core/platform/telegram_launch.dart';
import 'package:commandvibe/features/join/data/join_repository.dart';

/// Signs a Telegram Mini App user in without a PIN when the server already knows their account.
class TelegramSignIn {
  TelegramSignIn(this._api, this._sessions, this._launch);

  final ApiClient _api;
  final SessionStore _sessions;
  final TelegramLaunch? _launch;

  /// The member signed in, or null outside Telegram or when this Telegram user has not joined the group yet.
  Future<JoinedMember?> signIn(String token) async {
    final launch = _launch;
    if (launch == null) {
      return null;
    }
    try {
      final json =
          await _api.post(
                '/auth/telegram',
                body: {'token': token, 'initData': launch.initData},
              )
              as Map<String, dynamic>;
      return storeSignedInSession(_sessions, json);
    } on ApiException catch (error) {
      if (error.statusCode == 404) {
        return null;
      }
      rethrow;
    }
  }
}
