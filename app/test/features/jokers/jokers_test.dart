import 'package:commandvibe/core/api/api_exception.dart';
import 'package:commandvibe/features/jokers/data/jokers_models.dart';
import 'package:commandvibe/features/jokers/ui/jokers_view_model.dart';
import 'package:commandvibe/features/standings/data/standings_models.dart';
import 'package:commandvibe/features/standings/data/standings_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ks_core/ks_core.dart';
import 'package:ks_core/testing.dart';

import 'fake_jokers_repository.dart';

RealtimeEvent _event(String type) => RealtimeEvent(
  topic: 'group:g1',
  type: type,
  data: const {},
  id: 'e-$type',
  serverTime: DateTime.utc(2026, 12),
);

class _Standings implements StandingsRepository {
  @override
  Future<Standings> standings(String groupId) async => const Standings(
    items: [
      StandingItem(
        memberId: 'me',
        displayName: 'Ira',
        points: 30,
        rank: 1,
        mine: true,
      ),
      StandingItem(
        memberId: 'm2',
        displayName: 'Taras',
        points: 20,
        rank: 2,
        mine: false,
      ),
    ],
    me: MyPlace(rank: 1, points: 30),
  );
}

void main() {
  group('Jokers', () {
    test('should read the balance, the run and what was spent today', () {
      final jokers = Jokers.fromJson({
        'available': 2,
        'nextIn': 1,
        'streakLength': 3,
        'used': [
          {'dayIndex': 4, 'kind': 'double'},
        ],
        'today': {'dayIndex': 4, 'done': true, 'used': 'double'},
      });
      expect(jokers.available, 2);
      expect(jokers.nextIn, 1);
      expect(jokers.today?.used, JokerKind.double);
      expect(jokers.today?.done, isTrue);
      expect(jokers.canSkip, isFalse);
      expect(jokers.canDouble, isFalse);
    });

    test(
      'should offer a skip only before the photo and nothing without a joker',
      () {
        expect(aJokers().canSkip, isTrue);
        expect(aJokers().canDouble, isTrue);
        expect(
          aJokers(today: const JokerToday(dayIndex: 4, done: true)).canSkip,
          isFalse,
        );
        expect(aJokers(available: 0).canDouble, isFalse);
        expect(aJokers(available: 0).canGift, isFalse);
        expect(aJokers(today: null).canDouble, isFalse);
      },
    );
  });

  group('JokersViewModel', () {
    late FakeJokersRepository repository;
    late FakeRealtimeClient realtime;
    late JokersViewModel viewModel;

    setUp(() {
      repository = FakeJokersRepository(aJokers());
      realtime = FakeRealtimeClient();
      viewModel = JokersViewModel(
        repository,
        _Standings(),
        realtime,
        groupId: 'g1',
      )..start();
    });

    tearDown(() => viewModel.dispose());

    test('should reread only on events that can change the jokers', () async {
      await pumpEventQueue();
      final before = repository.reads;
      for (final type in [
        'like.changed',
        'vote.cast',
        'roulette.spin',
        'santa.changed',
      ]) {
        realtime.emit(_event(type));
      }
      await pumpEventQueue();
      expect(repository.reads, before);

      realtime.emit(_event('submission.created'));
      await pumpEventQueue();
      expect(repository.reads, before + 1);
    });

    test('should load the jokers and spend one', () async {
      await pumpEventQueue();
      expect(viewModel.jokers?.available, 1);
      repository.next = aJokers(
        available: 0,
        today: const JokerToday(dayIndex: 4, done: false, used: JokerKind.skip),
      );
      await viewModel.use(JokerKind.skip);
      expect(repository.uses.single.$1, JokerKind.skip);
      expect(viewModel.jokers?.today?.used, JokerKind.skip);
      expect(viewModel.message, isNull);
    });

    test('should say why a joker was refused', () async {
      await pumpEventQueue();
      for (final (code, message) in [
        ('no_joker', JokersMessage.none),
        ('joker_used_today', JokersMessage.usedToday),
        ('already_done', JokersMessage.alreadyDone),
        ('boom', JokersMessage.failed),
      ]) {
        repository.error = ApiException(409, code: code);
        await viewModel.use(JokerKind.double);
        expect(viewModel.message, message);
      }
    });

    test(
      'should offer the other players as gift receivers and give to one',
      () async {
        await pumpEventQueue();
        final receivers = await viewModel.giftReceivers();
        expect(receivers.map((item) => item.displayName), ['Taras']);
        await viewModel.gift('m2');
        expect(repository.uses.single, (JokerKind.gift, 'm2'));
      },
    );
  });
}
