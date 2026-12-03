import 'package:commandvibe/core/api/api_client.dart';
import 'package:commandvibe/core/api/api_exception.dart';
import 'package:flutter/foundation.dart';

enum WebhookKind { slack, teams }

/// What the organizer sees of the group's webhook: the service and a hint of the link.
@immutable
class ChatWebhookState {
  const ChatWebhookState({this.kind, this.hint});

  /// Null while no webhook is set.
  final WebhookKind? kind;
  final String? hint;
}

/// The server refused: `invalid_webhook_url`, `wrong_kind`, `webhook_failed`, `no_webhook`.
class ChatWebhookRefused implements Exception {
  const ChatWebhookRefused(this.code);

  final String? code;
}

abstract interface class ChatWebhookRepository {
  /// Null when the server has Slack and Teams news off.
  Future<ChatWebhookState?> load(String groupId);

  Future<ChatWebhookState> save(String groupId, WebhookKind kind, String url);

  /// Posts a hello to the channel now.
  Future<void> sendTest(String groupId);

  Future<void> remove(String groupId);
}

class ApiChatWebhookRepository implements ChatWebhookRepository {
  ApiChatWebhookRepository(this._api);

  final ApiClient _api;

  String _path(String groupId) => '/groups/$groupId/chat-webhook';

  @override
  Future<ChatWebhookState?> load(String groupId) async {
    try {
      return _stateOf(await _api.get(_path(groupId)));
    } on ApiException catch (error) {
      if (error.statusCode == 404) {
        return null;
      }
      rethrow;
    }
  }

  @override
  Future<ChatWebhookState> save(String groupId, WebhookKind kind, String url) =>
      _refusing(
        () async => _stateOf(
          await _api.put(_path(groupId), body: {'kind': kind.name, 'url': url}),
        ),
      );

  @override
  Future<void> sendTest(String groupId) =>
      _refusing(() => _api.post('${_path(groupId)}/test'));

  @override
  Future<void> remove(String groupId) => _api.delete(_path(groupId));

  ChatWebhookState _stateOf(Object? json) {
    final map = json as Map<String, dynamic>? ?? const {};
    return ChatWebhookState(
      kind: WebhookKind.values.asNameMap()[map['kind']],
      hint: map['hint'] as String?,
    );
  }

  Future<T> _refusing<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on ApiException catch (error) {
      if (error.statusCode >= 400 && error.statusCode < 600) {
        throw ChatWebhookRefused(error.code);
      }
      rethrow;
    }
  }
}
