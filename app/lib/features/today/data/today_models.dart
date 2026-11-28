import 'package:commandvibe/features/calendar/data/calendar_models.dart';
import 'package:flutter/foundation.dart';

enum TodayStatus { notConfigured, beforeStart, active, finished }

TodayStatus _statusOf(Object? wire) => switch (wire) {
  'before_start' => TodayStatus.beforeStart,
  'active' => TodayStatus.active,
  'finished' => TodayStatus.finished,
  _ => TodayStatus.notConfigured,
};

/// One run of the roulette; every client animates it from [startAt] on the server's clock.
@immutable
class SpinInfo {
  const SpinInfo({
    required this.startAt,
    required this.duration,
    required this.doors,
    required this.winnerIndex,
    required this.by,
  });

  factory SpinInfo.fromJson(Map<String, dynamic> json) => SpinInfo(
    startAt: DateTime.parse(json['startAt'] as String),
    duration: Duration(milliseconds: json['durationMs'] as int),
    doors: [for (final door in (json['doors'] as List<dynamic>)) door as int],
    winnerIndex: json['winnerIndex'] as int,
    by: json['by'] as String,
  );

  final DateTime startAt;
  final Duration duration;

  /// Day indexes around the wheel, in order; never task titles.
  final List<int> doors;
  final int winnerIndex;

  /// `member` or `game`.
  final String by;
}

/// The meeting's people wheel; animated like the doors wheel, with names around it.
@immutable
class MemberSpinInfo {
  const MemberSpinInfo({
    required this.startAt,
    required this.duration,
    required this.names,
    required this.winnerIndex,
  });

  factory MemberSpinInfo.fromJson(Map<String, dynamic> json) => MemberSpinInfo(
    startAt: DateTime.parse(json['startAt'] as String),
    duration: Duration(milliseconds: json['durationMs'] as int),
    names: [
      for (final candidate in json['candidates'] as List<dynamic>)
        (candidate as Map<String, dynamic>)['displayName'] as String,
    ],
    winnerIndex: json['winnerIndex'] as int,
  );

  final DateTime startAt;
  final Duration duration;
  final List<String> names;
  final int winnerIndex;

  String get winner => names[winnerIndex];

  /// The same timeline as a doors spin, so the same motion plays it.
  SpinInfo get asSpin => SpinInfo(
    startAt: startAt,
    duration: duration,
    doors: List.generate(names.length, (index) => index),
    winnerIndex: winnerIndex,
    by: 'game',
  );
}

@immutable
class TodayDay {
  const TodayDay({
    required this.day,
    this.pickerMemberId,
    this.pickDeadlineAt,
    this.isMyTurn,
    this.spin,
    this.memberSpin,
    this.canStartWheel = false,
    this.pickerChosen = false,
  });

  factory TodayDay.fromJson(Map<String, dynamic> json) => TodayDay(
    day: CalendarDay.fromJson(json),
    pickerMemberId: json['pickerMemberId'] as String?,
    pickDeadlineAt: json['pickDeadlineAt'] == null
        ? null
        : DateTime.parse(json['pickDeadlineAt'] as String),
    isMyTurn: json['isMyTurn'] as bool?,
    spin: json['spin'] == null
        ? null
        : SpinInfo.fromJson(json['spin'] as Map<String, dynamic>),
    memberSpin: json['memberSpin'] == null
        ? null
        : MemberSpinInfo.fromJson(json['memberSpin'] as Map<String, dynamic>),
    canStartWheel: json['canStartWheel'] as bool? ?? false,
    pickerChosen: json['pickerChosen'] as bool? ?? false,
  );

  final CalendarDay day;
  final String? pickerMemberId;
  final DateTime? pickDeadlineAt;

  /// Present only while the roulette waits: whether the viewer has to spin.
  final bool? isMyTurn;
  final SpinInfo? spin;
  final MemberSpinInfo? memberSpin;

  /// Organizer, meeting mode: the people wheel waits to be started.
  final bool canStartWheel;

  /// Big screen: someone was picked to spin, without saying who.
  final bool pickerChosen;
}

@immutable
class Today {
  const Today({required this.status, this.day, required this.serverTime});

  factory Today.fromJson(Map<String, dynamic> json) => Today(
    status: _statusOf(json['status']),
    day: json['day'] == null
        ? null
        : TodayDay.fromJson(json['day'] as Map<String, dynamic>),
    serverTime: DateTime.parse(json['serverTime'] as String),
  );

  final TodayStatus status;
  final TodayDay? day;
  final DateTime serverTime;
}
