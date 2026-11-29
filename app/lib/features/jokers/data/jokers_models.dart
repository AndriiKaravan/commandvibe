import 'package:flutter/foundation.dart';

/// What a joker does: skip a day, double a day's base points, or go to someone else.
enum JokerKind { skip, double, gift }

/// The open day a joker can be spent on.
@immutable
class JokerToday {
  const JokerToday({required this.dayIndex, required this.done, this.used});

  factory JokerToday.fromJson(Map<String, dynamic> json) => JokerToday(
    dayIndex: json['dayIndex'] as int,
    done: json['done'] as bool? ?? false,
    used: JokerKind.values.asNameMap()[json['used']],
  );

  final int dayIndex;

  /// Whether the viewer already sent today's photo.
  final bool done;

  /// The joker spent on this day; one per day.
  final JokerKind? used;
}

/// Jokers earned for days done in a row, and what can be done with them today.
@immutable
class Jokers {
  const Jokers({
    required this.available,
    required this.nextIn,
    required this.streakLength,
    this.today,
  });

  factory Jokers.fromJson(Map<String, dynamic> json) => Jokers(
    available: json['available'] as int,
    nextIn: json['nextIn'] as int,
    streakLength: json['streakLength'] as int,
    today: json['today'] == null
        ? null
        : JokerToday.fromJson(json['today'] as Map<String, dynamic>),
  );

  final int available;

  /// Days done in a row still needed for the next joker.
  final int nextIn;
  final int streakLength;
  final JokerToday? today;

  bool get _canSpend => available > 0 && today != null && today!.used == null;

  bool get canSkip => _canSpend && !today!.done;
  bool get canDouble => _canSpend;
  bool get canGift => available > 0;
}
