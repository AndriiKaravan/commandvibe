import 'package:commandvibe/core/api/api_client.dart';
import 'package:commandvibe/features/santa/data/santa_models.dart';

abstract interface class SantaRepository {
  Future<SantaState> load(String groupId);

  /// Organizer: turns Santa on or changes its dates and budget.
  Future<SantaState> configure(
    String groupId, {
    required DateTime drawAt,
    String? budget,
    String? exchangeDate,
  });

  /// Organizer: turns Santa off before the draw.
  Future<void> disable(String groupId);

  /// Takes part, or updates the wishlist.
  Future<SantaState> join(String groupId, String wishlist);

  Future<void> leave(String groupId);

  /// Organizer: draws the names now.
  Future<SantaState> draw(String groupId);

  /// Giver: an anonymous hint to the receiver.
  Future<void> hint(String groupId, String text);
}

class ApiSantaRepository implements SantaRepository {
  ApiSantaRepository(this._api);

  final ApiClient _api;

  String _path(String groupId) => '/groups/$groupId/santa';

  SantaState _state(Object? json) =>
      SantaState.fromJson(json! as Map<String, dynamic>);

  @override
  Future<SantaState> load(String groupId) async =>
      _state(await _api.get(_path(groupId)));

  @override
  Future<SantaState> configure(
    String groupId, {
    required DateTime drawAt,
    String? budget,
    String? exchangeDate,
  }) async => _state(
    await _api.put(
      _path(groupId),
      body: {
        'drawAt': drawAt.toUtc().toIso8601String(),
        'budget': ?budget,
        'exchangeDate': ?exchangeDate,
      },
    ),
  );

  @override
  Future<void> disable(String groupId) => _api.delete(_path(groupId));

  @override
  Future<SantaState> join(String groupId, String wishlist) async => _state(
    await _api.put('${_path(groupId)}/me', body: {'wishlist': wishlist}),
  );

  @override
  Future<void> leave(String groupId) => _api.delete('${_path(groupId)}/me');

  @override
  Future<SantaState> draw(String groupId) async =>
      _state(await _api.post('${_path(groupId)}/draw'));

  @override
  Future<void> hint(String groupId, String text) =>
      _api.post('${_path(groupId)}/hints', body: {'text': text});
}
