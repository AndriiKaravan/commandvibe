import 'dart:async';

import 'package:commandvibe/core/api/api_exception.dart';
import 'package:commandvibe/features/jokers/data/jokers_models.dart';
import 'package:commandvibe/features/jokers/data/jokers_repository.dart';
import 'package:commandvibe/features/standings/data/standings_models.dart';
import 'package:commandvibe/features/standings/data/standings_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:ks_core/ks_core.dart';

enum JokersMessage { none, usedToday, alreadyDone, failed }

/// The player's jokers, kept fresh over the group topic: photos and spent jokers change them.
/// What can move a streak or a balance; likes, votes and spins cannot, and every reread costs the server.
const _jokerEvents = {
  'day.opened',
  'joker.used',
  'photos.revealed',
  'submission.created',
  'submission.replaced',
  'submission.hidden',
  'submission.restored',
};

class JokersViewModel extends ChangeNotifier {
  JokersViewModel(
    this._repository,
    this._standings,
    this._realtime, {
    required this.groupId,
  });

  final JokersRepository _repository;
  final StandingsRepository _standings;
  final RealtimeClient _realtime;
  final String groupId;

  final List<StreamSubscription<void>> _listeners = [];
  RealtimeSubscription? _subscription;
  Jokers? _jokers;
  JokersMessage? _message;
  bool _disposed = false;

  Jokers? get jokers => _jokers;
  JokersMessage? get message => _message;

  void start() {
    final subscription = _subscription = _realtime.subscribe('group:$groupId');
    _listeners
      ..add(subscription.resyncs.listen((_) => _load()))
      ..add(
        subscription.events
            .where((event) => _jokerEvents.contains(event.type))
            .listen((_) => _load()),
      );
  }

  Future<void> use(JokerKind kind) =>
      _act(() => _repository.use(groupId, kind));

  Future<void> gift(String memberId) =>
      _act(() => _repository.use(groupId, JokerKind.gift, to: memberId));

  /// Everyone else in the rating; a joker cannot go to oneself.
  Future<List<StandingItem>> giftReceivers() async => [
    for (final item in (await _standings.standings(groupId)).items)
      if (!item.mine) item,
  ];

  Future<void> _act(Future<Jokers> Function() action) async {
    _message = null;
    try {
      _jokers = await action();
    } on ApiException catch (failure) {
      _message = switch (failure.code) {
        'no_joker' => JokersMessage.none,
        'joker_used_today' => JokersMessage.usedToday,
        'already_done' => JokersMessage.alreadyDone,
        _ => JokersMessage.failed,
      };
    } on NetworkException {
      _message = JokersMessage.failed;
    }
    _notify();
  }

  Future<void> _load() async {
    try {
      _jokers = await _repository.jokers(groupId);
    } on ApiException {
      // A non-player or a finished game has no jokers; the card stays hidden.
      _jokers = null;
    } on NetworkException {
      return;
    }
    _notify();
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    for (final listener in _listeners) {
      listener.cancel();
    }
    _subscription?.cancel();
    super.dispose();
  }
}
