import 'package:commandvibe/core/api/api_client.dart';
import 'package:commandvibe/features/prizes/data/prizes_models.dart';

abstract interface class PrizesRepository {
  Future<Prizes> load(String groupId);

  /// Organizer: empty names are dropped by the server.
  Future<Prizes> save(String groupId, Prizes prizes);
}

class ApiPrizesRepository implements PrizesRepository {
  ApiPrizesRepository(this._api);

  final ApiClient _api;

  @override
  Future<Prizes> load(String groupId) async => Prizes.fromJson(
    await _api.get('/groups/$groupId/prizes') as Map<String, dynamic>,
  );

  @override
  Future<Prizes> save(String groupId, Prizes prizes) async => Prizes.fromJson(
    await _api.put(
          '/groups/$groupId/prizes',
          body: {
            'places': prizes.places,
            'fastest': ?prizes.fastest,
            'popular': ?prizes.popular,
            'sympathy': ?prizes.sympathy,
            'showNow': prizes.showNow,
          },
        )
        as Map<String, dynamic>,
  );
}
