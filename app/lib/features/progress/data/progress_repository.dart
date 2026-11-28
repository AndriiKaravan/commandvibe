import 'package:commandvibe/core/api/api_client.dart';
import 'package:commandvibe/features/progress/data/progress_models.dart';

abstract interface class ProgressRepository {
  Future<GameProgress> progress(String groupId);

  /// Nudges everyone who has not done today's task; returns how many.
  Future<int> nudge(String groupId);
}

class ApiProgressRepository implements ProgressRepository {
  ApiProgressRepository(this._api);

  final ApiClient _api;

  @override
  Future<GameProgress> progress(String groupId) async => GameProgress.fromJson(
    await _api.get('/groups/$groupId/progress') as Map<String, dynamic>,
  );

  @override
  Future<int> nudge(String groupId) async =>
      ((await _api.post('/groups/$groupId/nudge')
                  as Map<String, dynamic>)['nudged']
              as num)
          .toInt();
}
