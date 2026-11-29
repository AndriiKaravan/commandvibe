import 'package:commandvibe/core/api/api_exception.dart';
import 'package:commandvibe/core/forms/field_rules.dart';
import 'package:commandvibe/features/santa/data/santa_models.dart';
import 'package:commandvibe/features/santa/data/santa_repository.dart';
import 'package:commandvibe/features/santa/ui/santa_view_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ks_core/ks_core.dart';
import 'package:ks_core/testing.dart';

class _FakeSanta implements SantaRepository {
  SantaState state = SantaState(
    enabled: true,
    drawAt: DateTime.utc(2026, 12, 10),
  );
  Object? error;
  final calls = <String>[];

  Future<SantaState> _answer(String call) async {
    calls.add(call);
    if (error != null) throw error!;
    return state;
  }

  @override
  Future<SantaState> load(String groupId) => _answer('load');

  @override
  Future<SantaState> configure(
    String groupId, {
    required DateTime drawAt,
    String? budget,
    String? exchangeDate,
  }) => _answer('configure $budget $exchangeDate');

  @override
  Future<void> disable(String groupId) => _answer('disable');

  @override
  Future<SantaState> join(String groupId, String wishlist) =>
      _answer('join $wishlist');

  @override
  Future<void> leave(String groupId) => _answer('leave');

  @override
  Future<SantaState> draw(String groupId) => _answer('draw');

  @override
  Future<void> hint(String groupId, String text) => _answer('hint $text');
}

void main() {
  group('SantaViewModel', () {
    late _FakeSanta repository;
    late FakeRealtimeClient realtime;
    late SantaViewModel viewModel;

    setUp(() async {
      repository = _FakeSanta();
      realtime = FakeRealtimeClient();
      viewModel = SantaViewModel(repository, realtime, groupId: 'g1')..start();
      await pumpEventQueue();
    });

    tearDown(() => viewModel.dispose());

    test('should load the state once it starts', () {
      expect(viewModel.state?.enabled, isTrue);
    });

    test('should read again on retry after a failed load', () async {
      final failing = _FakeSanta()..error = NetworkException('offline');
      final retried = SantaViewModel(failing, realtime, groupId: 'g1')..start();
      addTearDown(retried.dispose);
      await pumpEventQueue();
      expect(retried.loadFailed, isTrue);

      failing.error = null;
      await retried.reload();

      expect(retried.state?.enabled, isTrue);
      expect(retried.loadFailed, isFalse);
    });

    test('should not send an empty wishlist', () async {
      await viewModel.join('   ');

      expect(viewModel.wishlistProblem, FieldProblem.empty);
      expect(repository.calls.where((c) => c.startsWith('join')), isEmpty);
    });

    test('should send a trimmed wishlist', () async {
      await viewModel.join('  книжки ');

      expect(repository.calls, contains('join книжки'));
      expect(viewModel.wishlistProblem, isNull);
    });

    test('should say there are too few people to draw', () async {
      repository.error = ApiException(422, code: 'santa_too_few');
      await viewModel.draw();

      expect(viewModel.failure, SantaFailure.tooFew);
    });

    test('should not send an empty hint', () async {
      await viewModel.hint('');

      expect(viewModel.hintProblem, FieldProblem.empty);
      expect(repository.calls.where((c) => c.startsWith('hint')), isEmpty);
    });

    test(
      'should read the state again when the server says Santa changed',
      () async {
        final before = repository.calls.where((c) => c == 'load').length;
        realtime.emit(
          RealtimeEvent(
            topic: 'group:g1',
            type: 'santa.changed',
            data: const {},
            id: 'e1',
            serverTime: DateTime.utc(2026, 12),
          ),
        );
        await pumpEventQueue();

        expect(repository.calls.where((c) => c == 'load').length, before + 1);
      },
    );
  });
}
