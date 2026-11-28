import 'package:commandvibe/core/analytics/app_analytics.dart';
import 'package:commandvibe/core/api/api_client.dart';

abstract interface class LikesRepository {
  /// Gives or takes back the caller's like under [authorMemberId]'s photo of [dayIndex].
  Future<void> setLiked(
    String groupId,
    int dayIndex,
    String authorMemberId,
    bool liked,
  );
}

class ApiLikesRepository implements LikesRepository {
  ApiLikesRepository(this._api, [this._analytics]);

  final ApiClient _api;
  final AppAnalytics? _analytics;

  @override
  Future<void> setLiked(
    String groupId,
    int dayIndex,
    String authorMemberId,
    bool liked,
  ) async {
    final path =
        '/groups/$groupId/days/$dayIndex/submissions/$authorMemberId/like';
    await (liked ? _api.put(path) : _api.delete(path));
    if (liked) {
      await _analytics?.log(AnalyticsEvent.likeGiven);
    }
  }
}
