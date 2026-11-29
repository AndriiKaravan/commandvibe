import 'package:commandvibe/features/prizes/data/prizes_models.dart';
import 'package:flutter/foundation.dart';

@immutable
class FinalPerson {
  const FinalPerson({required this.displayName, this.avatar, this.value = 0});

  factory FinalPerson.fromJson(Map<String, dynamic> json, String valueKey) =>
      FinalPerson(
        displayName: json['displayName'] as String,
        avatar: json['avatar'] as String?,
        value: json[valueKey] as int? ?? 0,
      );

  final String displayName;
  final String? avatar;

  /// Points for a place, first places, likes or fans, by context.
  final int value;
}

@immutable
class FinalPlace {
  const FinalPlace({required this.rank, required this.person});

  final int rank;
  final FinalPerson person;
}

/// The end of the game: places, the three awards and the prizes, opened for everyone.
@immutable
class FinalData {
  const FinalData({
    required this.top,
    required this.prizes,
    this.fastest,
    this.popularPhoto,
    this.popularDay,
    this.sympathy,
  });

  factory FinalData.fromJson(Map<String, dynamic> json) {
    final nominations = json['nominations'] as Map<String, dynamic>? ?? {};
    final popular = nominations['popularPhoto'] as Map<String, dynamic>?;
    return FinalData(
      top: [
        for (final place in json['top'] as List<dynamic>)
          FinalPlace(
            rank: (place as Map<String, dynamic>)['rank'] as int,
            person: FinalPerson.fromJson(place, 'points'),
          ),
      ],
      fastest: switch (nominations['fastest']) {
        final Map<String, dynamic> m => FinalPerson.fromJson(m, 'firstPlaces'),
        _ => null,
      },
      popularPhoto: popular == null
          ? null
          : FinalPerson.fromJson(popular, 'likes'),
      popularDay: popular?['dayIndex'] as int?,
      sympathy: switch (nominations['sympathy']) {
        final Map<String, dynamic> m => FinalPerson.fromJson(m, 'fans'),
        _ => null,
      },
      prizes: Prizes.fromJson(json['prizes'] as Map<String, dynamic>),
    );
  }

  final List<FinalPlace> top;
  final FinalPerson? fastest;
  final FinalPerson? popularPhoto;
  final int? popularDay;
  final FinalPerson? sympathy;
  final Prizes prizes;
}

/// Group numbers for the organizer; there is no person in it by design.
/// The organizer's game before this one, in group numbers.
@immutable
class PreviousGame {
  const PreviousGame({
    required this.groupName,
    required this.finishedAt,
    required this.days,
    required this.active,
    required this.playedShare,
    required this.averageShare,
    required this.photos,
  });

  factory PreviousGame.fromJson(Map<String, dynamic> json) => PreviousGame(
    groupName: json['groupName'] as String,
    finishedAt: DateTime.parse(json['finishedAt'] as String),
    days: json['days'] as int,
    active: json['active'] as int,
    playedShare: (json['playedShare'] as num).toDouble(),
    averageShare: (json['averageShare'] as num).toDouble(),
    photos: json['photos'] as int,
  );

  final String groupName;
  final DateTime finishedAt;
  final int days;
  final int active;
  final double playedShare;
  final double averageShare;
  final int photos;
}

@immutable
class HrReport {
  const HrReport({
    required this.joined,
    required this.active,
    required this.played,
    required this.playedShare,
    required this.days,
    required this.tasks,
    this.averageShare = 0,
    this.departments = const [],
    this.hiddenDepartments = 0,
    this.previous,
  });

  factory HrReport.fromJson(Map<String, dynamic> json) {
    final engagement = json['engagement'] as Map<String, dynamic>;
    return HrReport(
      joined: engagement['joined'] as int,
      active: engagement['active'] as int,
      played: engagement['played'] as int,
      playedShare: (engagement['playedShare'] as num).toDouble(),
      averageShare: (engagement['averageShare'] as num? ?? 0).toDouble(),
      days: [
        for (final day in json['days'] as List<dynamic>)
          (
            dayIndex: (day as Map<String, dynamic>)['dayIndex'] as int,
            done: day['done'] as int,
            total: day['total'] as int,
            share: (day['share'] as num).toDouble(),
            likes: day['likes'] as int? ?? 0,
            change: (day['change'] as num?)?.toDouble(),
          ),
      ],
      tasks: [
        for (final task in json['tasks'] as List<dynamic>)
          (
            dayIndex: (task as Map<String, dynamic>)['dayIndex'] as int,
            title: task['title'] as String,
            done: task['done'] as int,
            likes: task['likes'] as int,
          ),
      ],
      departments: [
        for (final item
            in ((json['departments'] as Map<String, dynamic>?)?['items']
                    as List<dynamic>? ??
                const []))
          (
            name: (item as Map<String, dynamic>)['name'] as String,
            active: item['active'] as int,
            played: item['played'] as int,
            playedShare: (item['playedShare'] as num).toDouble(),
            averageShare: (item['averageShare'] as num).toDouble(),
          ),
      ],
      hiddenDepartments:
          (json['departments'] as Map<String, dynamic>?)?['hidden'] as int? ??
          0,
      previous: json['previous'] == null
          ? null
          : PreviousGame.fromJson(json['previous'] as Map<String, dynamic>),
    );
  }

  final int joined;
  final int active;
  final int played;
  final double playedShare;

  /// The average share of players who did a day, over the opened days.
  final double averageShare;

  /// `change`: the share against the day before; null on the first day.
  final List<
    ({
      int dayIndex,
      int done,
      int total,
      double share,
      int likes,
      double? change,
    })
  >
  days;

  /// Only departments of five players or more (design 10).
  final List<
    ({
      String name,
      int active,
      int played,
      double playedShare,
      double averageShare,
    })
  >
  departments;

  /// Smaller departments, left out so no one can be singled out.
  final int hiddenDepartments;
  final PreviousGame? previous;
  final List<({int dayIndex, String title, int done, int likes})> tasks;
}

/// A rendered final video: its length and how many days' photos it shows.
@immutable
class FinalVideo {
  const FinalVideo({required this.seconds, required this.photos});

  factory FinalVideo.fromJson(Map<String, dynamic> json) => FinalVideo(
    seconds: (json['seconds'] as num).round(),
    photos: json['photos'] as int,
  );

  final int seconds;
  final int photos;
}
