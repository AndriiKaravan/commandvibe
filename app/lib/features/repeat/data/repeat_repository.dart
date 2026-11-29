import 'package:commandvibe/core/api/api_client.dart';
import 'package:commandvibe/core/platform/session_store.dart';
import 'package:commandvibe/features/groups/data/groups_repository.dart';
import 'package:commandvibe/features/join/data/join_repository.dart';

/// "New game with this team": the organizer's restart and the players' one-tap way into it.
abstract interface class RepeatRepository {
  /// Organizer: a fresh group with the finished one's settings, starting on [startDate].
  Future<CreatedGroup> repeat(
    String groupId, {
    required DateTime startDate,
    String? name,
  });

  /// Player of the finished group: joins the next game and signs this device into it.
  Future<JoinedMember> joinNextGame(
    String groupId, {
    required String consentVersion,
  });
}

class ApiRepeatRepository implements RepeatRepository {
  ApiRepeatRepository(this._api, this._sessions);

  final ApiClient _api;
  final SessionStore _sessions;

  @override
  Future<CreatedGroup> repeat(
    String groupId, {
    required DateTime startDate,
    String? name,
  }) async {
    final json =
        await _api.post(
              '/groups/$groupId/repeat',
              body: {'startDate': _localDate(startDate), 'name': ?name},
            )
            as Map<String, dynamic>;
    final group = json['group'] as Map<String, dynamic>;
    return CreatedGroup(
      groupId: group['id'] as String,
      name: group['name'] as String,
      inviteUrl: json['inviteUrl'] as String,
    );
  }

  @override
  Future<JoinedMember> joinNextGame(
    String groupId, {
    required String consentVersion,
  }) async => storeSignedInSession(
    _sessions,
    await _api.post(
          '/groups/$groupId/next-game/join',
          body: {
            'consent': {'version': consentVersion},
          },
        )
        as Map<String, dynamic>,
  );

  static String _localDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
