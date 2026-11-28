import 'package:commandvibe/features/today/data/today_models.dart';
import 'package:flutter/foundation.dart';

@immutable
class ScreenLeader {
  const ScreenLeader({
    required this.displayName,
    required this.points,
    required this.rank,
    this.avatar,
  });

  factory ScreenLeader.fromJson(Map<String, dynamic> json) => ScreenLeader(
    displayName: json['displayName'] as String,
    points: json['points'] as int,
    rank: json['rank'] as int,
    avatar: json['avatar'] as String?,
  );

  final String displayName;
  final int points;
  final int rank;
  final String? avatar;
}

/// What the meeting room's TV shows: today, how far the group got, the leaders.
@immutable
class ScreenData {
  const ScreenData({
    required this.groupName,
    required this.today,
    required this.leaders,
    this.progress,
  });

  factory ScreenData.fromJson(Map<String, dynamic> json) => ScreenData(
    groupName: json['groupName'] as String,
    today: Today.fromJson(json['today'] as Map<String, dynamic>),
    progress: switch (json['progress']) {
      {'done': final int done, 'total': final int total} => (
        done: done,
        total: total,
      ),
      _ => null,
    },
    leaders: [
      for (final leader in json['leaders'] as List<dynamic>)
        ScreenLeader.fromJson(leader as Map<String, dynamic>),
    ],
  );

  final String groupName;
  final Today today;
  final ({int done, int total})? progress;
  final List<ScreenLeader> leaders;
}
