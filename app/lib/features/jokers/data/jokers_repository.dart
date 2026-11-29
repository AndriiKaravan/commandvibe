import 'package:commandvibe/core/api/api_client.dart';
import 'package:commandvibe/features/jokers/data/jokers_models.dart';

abstract interface class JokersRepository {
  Future<Jokers> jokers(String groupId);

  /// Spends one joker on today, or gives one to the member [to].
  Future<Jokers> use(String groupId, JokerKind kind, {String? to});
}

class ApiJokersRepository implements JokersRepository {
  ApiJokersRepository(this._api);

  final ApiClient _api;

  @override
  Future<Jokers> jokers(String groupId) async => Jokers.fromJson(
    await _api.get('/groups/$groupId/me/jokers') as Map<String, dynamic>,
  );

  @override
  Future<Jokers> use(String groupId, JokerKind kind, {String? to}) async =>
      Jokers.fromJson(
        await _api.post(
              '/groups/$groupId/me/jokers',
              body: {'kind': kind.name, 'to': ?to},
            )
            as Map<String, dynamic>,
      );
}
