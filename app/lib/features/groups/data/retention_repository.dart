import 'package:commandvibe/core/api/api_client.dart';

/// Deleting a group (after a day to change one's mind) and the organizer's whole account.
abstract interface class RetentionRepository {
  /// Schedules the erasure; returns when it will happen.
  Future<DateTime> requestDeletion(String groupId);

  Future<void> cancelDeletion(String groupId);

  /// Erases the account and every group it owns, at once.
  Future<void> deleteAccount();
}

class ApiRetentionRepository implements RetentionRepository {
  ApiRetentionRepository(this._api);

  final ApiClient _api;

  @override
  Future<DateTime> requestDeletion(String groupId) async {
    final json =
        await _api.post('/groups/$groupId/deletion') as Map<String, dynamic>;
    return DateTime.parse(json['executeAt'] as String);
  }

  @override
  Future<void> cancelDeletion(String groupId) =>
      _api.delete('/groups/$groupId/deletion');

  @override
  Future<void> deleteAccount() => _api.delete('/me/account');
}
