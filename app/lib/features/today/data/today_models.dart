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

/// One closed card of a vote: what kind of task it is, never which.
@immutable
class VoteOption {
  const VoteOption({
    required this.dayIndex,
    required this.categories,
    required this.custom,
  });

  factory VoteOption.fromJson(Map<String, dynamic> json) => VoteOption(
    dayIndex: json['dayIndex'] as int,
    categories: [
      for (final name in json['categories'] as List<dynamic>)
        ?GameCategory.values.asNameMap()[name],
    ],
    custom: json['custom'] as bool? ?? false,
  );

  final int dayIndex;
  final List<GameCategory> categories;

  /// The organizer wrote this task: it has no category.
  final bool custom;
}

/// Vote mode: the cards, my card and, once over, how the group voted.
@immutable
class VoteInfo {
  const VoteInfo({
    required this.options,
    required this.deadlineAt,
    required this.total,
    this.myVote,
    this.winnerIndex,
    this.counts,
  });

  factory VoteInfo.fromJson(Map<String, dynamic> json) => VoteInfo(
    options: [
      for (final option in json['options'] as List<dynamic>)
        VoteOption.fromJson(option as Map<String, dynamic>),
    ],
    deadlineAt: DateTime.parse(json['deadlineAt'] as String),
    total: json['total'] as int? ?? 0,
    myVote: json['myVote'] as int?,
    winnerIndex: json['winnerIndex'] as int?,
    counts: (json['counts'] as List<dynamic>?)?.cast<int>(),
  );

  final List<VoteOption> options;
  final DateTime deadlineAt;

  /// How many players have voted so far; never who for what.
  final int total;
  final int? myVote;
  final int? winnerIndex;
  final List<int>? counts;

  bool get isOver => winnerIndex != null;
}

/// Surprise mode: the day is still hidden, or open with double points until [doubleUntil].
@immutable
class SurpriseInfo {
  const SurpriseInfo({required this.waiting, this.doubleUntil});

  factory SurpriseInfo.fromJson(Map<String, dynamic> json) => SurpriseInfo(
    waiting: json['waiting'] as bool? ?? false,
    doubleUntil: json['doubleUntil'] == null
        ? null
        : DateTime.parse(json['doubleUntil'] as String),
  );

  final bool waiting;
  final DateTime? doubleUntil;
}

/// Someone the viewer does today's task with.
@immutable
class PairPartner {
  const PairPartner({
    required this.memberId,
    required this.displayName,
    this.avatar,
  });

  factory PairPartner.fromJson(Map<String, dynamic> json) => PairPartner(
    memberId: json['memberId'] as String,
    displayName: json['displayName'] as String,
    avatar: json['avatar'] as String?,
  );

  final String memberId;
  final String displayName;
  final String? avatar;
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
    this.vote,
    this.canCloseVote = false,
    this.surprise,
    this.myPair = const [],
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
    vote: json['vote'] == null
        ? null
        : VoteInfo.fromJson(json['vote'] as Map<String, dynamic>),
    canCloseVote: json['canCloseVote'] as bool? ?? false,
    surprise: json['surprise'] == null
        ? null
        : SurpriseInfo.fromJson(json['surprise'] as Map<String, dynamic>),
    myPair: [
      for (final partner in json['myPair'] as List<dynamic>? ?? const [])
        PairPartner.fromJson(partner as Map<String, dynamic>),
    ],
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
  final VoteInfo? vote;

  /// Organizer, vote mode: the vote can be ended now.
  final bool canCloseVote;
  final SurpriseInfo? surprise;

  /// Pairs mode: who the viewer does today's task with; empty when unpaired.
  final List<PairPartner> myPair;
}

@immutable
class Today {
  const Today({
    required this.status,
    this.day,
    required this.serverTime,
    this.mode = GameMode.auto,
  });

  factory Today.fromJson(Map<String, dynamic> json) => Today(
    status: _statusOf(json['status']),
    mode:
        GameMode.values.asNameMap()[(json['game']
            as Map<String, dynamic>?)?['mode']] ??
        GameMode.auto,
    day: json['day'] == null
        ? null
        : TodayDay.fromJson(json['day'] as Map<String, dynamic>),
    serverTime: DateTime.parse(json['serverTime'] as String),
  );

  final TodayStatus status;
  final GameMode mode;
  final TodayDay? day;
  final DateTime serverTime;
}
