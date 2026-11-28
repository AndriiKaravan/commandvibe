import 'package:commandvibe/core/api/api_client.dart';
import 'package:commandvibe/features/screen/data/screen_models.dart';

abstract interface class ScreenRepository {
  /// Organizer: a new read-only link; the previous one stops working.
  Future<String> issue(String groupId);

  Future<void> revoke(String groupId);

  /// What the TV shows; needs no session.
  Future<ScreenData> view(String token);
}

class ApiScreenRepository implements ScreenRepository {
  ApiScreenRepository(this._api);

  final ApiClient _api;

  @override
  Future<String> issue(String groupId) async =>
      (await _api.post('/groups/$groupId/screen')
              as Map<String, dynamic>)['url']
          as String;

  @override
  Future<void> revoke(String groupId) => _api.delete('/groups/$groupId/screen');

  @override
  Future<ScreenData> view(String token) async => ScreenData.fromJson(
    await _api.get('/screen/${Uri.encodeComponent(token)}')
        as Map<String, dynamic>,
    base: _api.baseUri,
  );
}
