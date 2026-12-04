import 'dart:async';

import 'package:commandvibe/core/api/api_client.dart';

/// The members this player chose not to see in one group.
///
/// Blocking hides their photos and comments from this player only, and tells the
/// organizer; the blocked member is not told.
abstract interface class BlocksRepository {
  /// The group id each time this person blocks or unblocks someone there.
  Stream<String> get changes;

  Future<Set<String>> blockedIn(String groupId);

  Future<void> block(String groupId, String memberId);

  Future<void> unblock(String groupId, String memberId);
}

class ApiBlocksRepository implements BlocksRepository {
  ApiBlocksRepository(this._api);

  final ApiClient _api;

  @override
  Future<Set<String>> blockedIn(String groupId) async {
    final response =
        await _api.get('/groups/$groupId/blocks') as Map<String, dynamic>;
    return {
      for (final id in response['memberIds'] as List<dynamic>) id as String,
    };
  }

  final _changes = StreamController<String>.broadcast();

  @override
  Stream<String> get changes => _changes.stream;

  @override
  Future<void> block(String groupId, String memberId) async {
    await _api.put('/groups/$groupId/blocks/$memberId');
    _changes.add(groupId);
  }

  @override
  Future<void> unblock(String groupId, String memberId) async {
    await _api.delete('/groups/$groupId/blocks/$memberId');
    _changes.add(groupId);
  }
}
