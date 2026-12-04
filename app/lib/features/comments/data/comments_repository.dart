import 'package:commandvibe/core/analytics/app_analytics.dart';
import 'package:commandvibe/core/api/api_client.dart';
import 'package:commandvibe/features/comments/data/comments_models.dart';
import 'package:commandvibe/features/photos/data/photos_models.dart';

abstract interface class CommentsRepository {
  Future<List<CommentItem>> list(
    String groupId,
    int dayIndex,
    String authorMemberId,
  );

  Future<CommentItem> add(
    String groupId,
    int dayIndex,
    String authorMemberId,
    String text,
  );

  Future<CommentItem> edit(
    String groupId,
    int dayIndex,
    String authorMemberId,
    String commentId,
    String text,
  );

  Future<void> delete(
    String groupId,
    int dayIndex,
    String authorMemberId,
    String commentId,
  );

  /// Tells the organizer about a comment; the writer is not told.
  Future<void> report(
    String groupId,
    int dayIndex,
    String authorMemberId,
    String commentId,
    ComplaintReason reason,
  );
}

class ApiCommentsRepository implements CommentsRepository {
  ApiCommentsRepository(this._api, [this._analytics]);

  final ApiClient _api;
  final AppAnalytics? _analytics;

  String _base(String groupId, int dayIndex, String authorMemberId) =>
      '/groups/$groupId/days/$dayIndex/submissions/$authorMemberId/comments';

  @override
  Future<List<CommentItem>> list(
    String groupId,
    int dayIndex,
    String authorMemberId,
  ) async {
    final json =
        await _api.get(_base(groupId, dayIndex, authorMemberId))
            as Map<String, dynamic>;
    return [
      for (final item in json['items'] as List<dynamic>)
        CommentItem.fromJson(item as Map<String, dynamic>),
    ];
  }

  @override
  Future<CommentItem> add(
    String groupId,
    int dayIndex,
    String authorMemberId,
    String text,
  ) async {
    final item = CommentItem.fromJson(
      await _api.post(
            _base(groupId, dayIndex, authorMemberId),
            body: {'text': text},
          )
          as Map<String, dynamic>,
    );
    await _analytics?.log(AnalyticsEvent.commentAdded);
    return item;
  }

  @override
  Future<CommentItem> edit(
    String groupId,
    int dayIndex,
    String authorMemberId,
    String commentId,
    String text,
  ) async => CommentItem.fromJson(
    await _api.patch(
          '${_base(groupId, dayIndex, authorMemberId)}/$commentId',
          body: {'text': text},
        )
        as Map<String, dynamic>,
  );

  @override
  Future<void> delete(
    String groupId,
    int dayIndex,
    String authorMemberId,
    String commentId,
  ) => _api.delete('${_base(groupId, dayIndex, authorMemberId)}/$commentId');

  @override
  Future<void> report(
    String groupId,
    int dayIndex,
    String authorMemberId,
    String commentId,
    ComplaintReason reason,
  ) => _api.post(
    '${_base(groupId, dayIndex, authorMemberId)}/$commentId/complaints',
    body: {'reason': reason.wire},
  );
}
