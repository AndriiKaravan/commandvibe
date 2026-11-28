import 'package:commandvibe/core/api/api_client.dart';
import 'package:commandvibe/core/api/api_exception.dart';
import 'package:flutter/foundation.dart';

@immutable
class TelegramLinkCode {
  const TelegramLinkCode({required this.code, required this.expiresAt});

  final String code;
  final DateTime expiresAt;

  /// The chat command that links the chat to the group.
  String get command => '/connect $code';
}

/// Raised when the server has no Telegram bot configured.
class TelegramUnavailableException implements Exception {
  const TelegramUnavailableException();
}

abstract interface class TelegramLinkRepository {
  /// Organizer only: a one-time code the bot accepts in the group chat.
  Future<TelegramLinkCode> issueCode(String groupId);
}

class ApiTelegramLinkRepository implements TelegramLinkRepository {
  ApiTelegramLinkRepository(this._api);

  final ApiClient _api;

  @override
  Future<TelegramLinkCode> issueCode(String groupId) async {
    try {
      final json =
          await _api.post('/groups/$groupId/telegram/link-code')
              as Map<String, dynamic>;
      return TelegramLinkCode(
        code: json['code'] as String,
        expiresAt: DateTime.parse(json['expiresAt'] as String),
      );
    } on ApiException catch (error) {
      if (error.statusCode == 404) {
        throw const TelegramUnavailableException();
      }
      rethrow;
    }
  }
}
