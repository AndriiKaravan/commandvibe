import 'package:commandvibe/features/jokers/data/jokers_models.dart';
import 'package:commandvibe/features/jokers/data/jokers_repository.dart';

Jokers aJokers({
  int available = 1,
  int nextIn = 2,
  JokerToday? today = const JokerToday(dayIndex: 4, done: false),
}) =>
    Jokers(available: available, nextIn: nextIn, streakLength: 3, today: today);

class FakeJokersRepository implements JokersRepository {
  FakeJokersRepository(this.next);

  Jokers next;
  Object? error;
  final List<(JokerKind, String?)> uses = [];
  int reads = 0;

  @override
  Future<Jokers> jokers(String groupId) async {
    reads++;
    return next;
  }

  @override
  Future<Jokers> use(String groupId, JokerKind kind, {String? to}) async {
    uses.add((kind, to));
    if (error != null) {
      throw error!;
    }
    return next;
  }
}
