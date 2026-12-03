import 'package:commandvibe/core/analytics/app_analytics.dart';
import 'package:commandvibe/core/api/api_client.dart';
import 'package:commandvibe/core/platform/photo_source.dart';
import 'package:commandvibe/features/photos/data/photo_type.dart';
import 'package:commandvibe/features/photos/data/photos_models.dart';

abstract interface class PhotosRepository {
  Future<DaySubmissions> day(String groupId, int dayIndex);

  /// The author keeps their photo of [dayIndex] out of the final, or lets it back in.
  Future<void> setHideFromFinal(String groupId, int dayIndex, bool hidden);

  /// The viewer opened [memberId]'s photo full screen.
  Future<void> recordView(String groupId, int dayIndex, String memberId);

  /// Uploads [photo]; with [replaces] it replaces the author's earlier version instead of creating.
  ///
  /// A [caption] goes with it; null sends none, so a replacement keeps the caption it had,
  /// and an empty one clears it.
  Future<SubmissionItem> submit(
    String groupId,
    int dayIndex,
    PickedPhoto photo, {
    String? replaces,
    String? caption,
  });

  /// Changes the caption of the author's photo [version]; an empty one removes it.
  Future<SubmissionItem> setCaption(
    String groupId,
    int dayIndex,
    String version,
    String caption,
  );

  Future<void> complain(
    String groupId,
    int dayIndex,
    String memberId,
    ComplaintReason reason,
  );

  Future<List<ComplaintItem>> complaints(String groupId);

  Future<void> setHidden(
    String groupId,
    int dayIndex,
    String memberId,
    bool hidden,
  );

  Future<void> dismiss(String groupId, int dayIndex, String memberId);
}

/// The header that carries a caption with an upload.
const captionHeader = 'x-photo-caption';

/// The longest caption the server keeps, in characters as a person counts them.
const maxCaptionLength = 140;

class ApiPhotosRepository implements PhotosRepository {
  ApiPhotosRepository(this._api, [this._analytics]);

  final ApiClient _api;
  final AppAnalytics? _analytics;

  @override
  Future<void> setHideFromFinal(String groupId, int dayIndex, bool hidden) =>
      _api.put(
        '/groups/$groupId/days/$dayIndex/submission/final',
        body: {'hidden': hidden},
      );

  @override
  Future<void> recordView(String groupId, int dayIndex, String memberId) =>
      _api.post('/groups/$groupId/days/$dayIndex/submissions/$memberId/view');

  @override
  Future<DaySubmissions> day(String groupId, int dayIndex) async =>
      DaySubmissions.fromJson(
        await _api.get('/groups/$groupId/days/$dayIndex/submissions')
            as Map<String, dynamic>,
        _api.baseUri,
      );

  @override
  Future<SubmissionItem> submit(
    String groupId,
    int dayIndex,
    PickedPhoto photo, {
    String? replaces,
    String? caption,
  }) async {
    final query = [
      'source=${photo.origin.name}',
      if (replaces != null) 'replaces=${Uri.encodeQueryComponent(replaces)}',
    ].join('&');
    final response = await _api.upload(
      replaces == null ? 'POST' : 'PUT',
      '/groups/$groupId/days/$dayIndex/submission?$query',
      photo.bytes,
      contentType: contentTypeOf(sniffPhotoType(photo.bytes)),
      // Percent-encoded: a header carries only ASCII, and a caption is in any language.
      headers: {
        if (caption != null) captionHeader: Uri.encodeComponent(caption),
      },
    );
    final item = SubmissionItem.fromJson(
      response! as Map<String, dynamic>,
      _api.baseUri,
    );
    if (replaces == null) {
      await _analytics?.log(AnalyticsEvent.photoSubmitted);
    }
    return item;
  }

  @override
  Future<SubmissionItem> setCaption(
    String groupId,
    int dayIndex,
    String version,
    String caption,
  ) async => SubmissionItem.fromJson(
    await _api.put(
          '/groups/$groupId/days/$dayIndex/submission/caption',
          body: {'caption': caption, 'version': version},
        )
        as Map<String, dynamic>,
    _api.baseUri,
  );

  @override
  Future<void> complain(
    String groupId,
    int dayIndex,
    String memberId,
    ComplaintReason reason,
  ) => _api.post(
    '/groups/$groupId/days/$dayIndex/submissions/$memberId/complaints',
    body: {'reason': reason.wire},
  );

  @override
  Future<List<ComplaintItem>> complaints(String groupId) async {
    final response =
        await _api.get('/groups/$groupId/complaints') as Map<String, dynamic>;
    return [
      for (final item in response['items'] as List<dynamic>)
        ComplaintItem.fromJson(item as Map<String, dynamic>),
    ];
  }

  @override
  Future<void> setHidden(
    String groupId,
    int dayIndex,
    String memberId,
    bool hidden,
  ) => _api.put(
    '/groups/$groupId/days/$dayIndex/submissions/$memberId/hidden',
    body: {'hidden': hidden},
  );

  @override
  Future<void> dismiss(
    String groupId,
    int dayIndex,
    String memberId,
  ) => _api.post(
    '/groups/$groupId/days/$dayIndex/submissions/$memberId/complaints/dismiss',
  );
}
