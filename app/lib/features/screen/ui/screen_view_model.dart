import 'dart:async';

import 'package:commandvibe/core/api/api_exception.dart';
import 'package:commandvibe/features/calendar/data/calendar_models.dart';
import 'package:commandvibe/features/screen/data/screen_models.dart';
import 'package:commandvibe/features/today/data/today_models.dart';
import 'package:commandvibe/features/today/ui/roulette_motion.dart';
import 'package:flutter/foundation.dart';

/// What the big screen shows in the middle, from the room's point of view.
sealed class ScreenStage {
  const ScreenStage();
}

class ScreenNothing extends ScreenStage {
  const ScreenNothing();
}

/// Meeting mode before the organizer starts the people wheel.
class ScreenWaitingMeeting extends ScreenStage {
  const ScreenWaitingMeeting();
}

class ScreenPeopleWheel extends ScreenStage {
  const ScreenPeopleWheel({
    required this.dayIndex,
    required this.motion,
    required this.names,
  });

  final int dayIndex;
  final RouletteMotion motion;
  final List<String> names;
}

/// Someone has to spin the doors wheel; [pickerName] is known in meeting mode.
class ScreenWaitingPicker extends ScreenStage {
  const ScreenWaitingPicker({this.pickerName});

  final String? pickerName;
}

class ScreenDoorsWheel extends ScreenStage {
  const ScreenDoorsWheel({
    required this.dayIndex,
    required this.motion,
    required this.doors,
  });

  final int dayIndex;
  final RouletteMotion motion;
  final List<int> doors;
}

/// Vote mode before the task opens: the closed cards and how many have voted, never who.
class ScreenVote extends ScreenStage {
  const ScreenVote(this.vote);

  final VoteInfo vote;
}

class ScreenTask extends ScreenStage {
  const ScreenTask(this.task);

  final TaskItem task;
}

/// The TV has no session and no realtime: it reads the screen every few seconds.
class ScreenViewModel extends ChangeNotifier {
  ScreenViewModel({
    required Future<ScreenData> Function() load,
    DateTime Function()? clock,
    this.interval = const Duration(seconds: 3),
  }) : _load = load,
       _clock = clock ?? DateTime.now;

  final Future<ScreenData> Function() _load;
  final DateTime Function() _clock;
  final Duration interval;

  Timer? _timer;
  ScreenData? _data;
  Duration _serverOffset = Duration.zero;
  ScreenStage _stage = const ScreenNothing();
  bool _gone = false;
  bool _disposed = false;
  final Map<String, RouletteMotion> _motions = {};
  final Set<String> _finished = {};

  ScreenData? get data => _data;
  ScreenStage get stage => _stage;

  /// The link was turned off or replaced.
  bool get gone => _gone;

  void start() {
    unawaited(refresh());
    _timer = Timer.periodic(interval, (_) => refresh());
  }

  Future<void> refresh() async {
    try {
      final data = await _load();
      if (_disposed) {
        return;
      }
      _data = data;
      _serverOffset = data.today.serverTime.difference(_clock());
      _gone = false;
      _derive();
    } on ApiException catch (error) {
      if (error.statusCode == 404) {
        _gone = true;
        _timer?.cancel();
      }
    } on Exception {
      // A dropped poll keeps the last picture; the next one tries again.
    }
    if (!_disposed) {
      notifyListeners();
    }
  }

  /// A wheel stopped on the TV: move on to what comes after it.
  void wheelFinished(String key) {
    _finished.add(key);
    _derive();
    notifyListeners();
  }

  RouletteMotion _motion(String key, SpinInfo spin) => _motions.putIfAbsent(
    key,
    () => RouletteMotion.from(
      spin: spin,
      localNow: _clock(),
      serverOffset: _serverOffset,
    ),
  );

  void _derive() {
    final entry = _data?.today.day;
    if (entry == null) {
      _stage = const ScreenNothing();
      return;
    }
    final index = entry.day.dayIndex;
    final people = entry.memberSpin;
    final peopleKey = 'people-$index';
    if (entry.day.state == DayState.picking) {
      if (people == null) {
        _stage = entry.pickerChosen
            ? const ScreenWaitingPicker()
            : const ScreenWaitingMeeting();
      } else if (!_finished.contains(peopleKey)) {
        _stage = ScreenPeopleWheel(
          dayIndex: index,
          motion: _motion(peopleKey, people.asSpin),
          names: people.names,
        );
      } else {
        _stage = ScreenWaitingPicker(pickerName: people.winner);
      }
      return;
    }
    if (entry.day.state == DayState.voting && entry.vote != null) {
      _stage = ScreenVote(entry.vote!);
      return;
    }
    final spin = entry.spin;
    final doorsKey = 'doors-$index';
    if (spin != null && !_finished.contains(doorsKey)) {
      _stage = ScreenDoorsWheel(
        dayIndex: index,
        motion: _motion(doorsKey, spin),
        doors: spin.doors,
      );
      return;
    }
    final task = entry.day.task;
    _stage = task == null ? const ScreenNothing() : ScreenTask(task);
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}
