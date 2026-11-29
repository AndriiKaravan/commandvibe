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
@immutable
class HrReport {
  const HrReport({
    required this.joined,
    required this.active,
    required this.played,
    required this.playedShare,
    required this.days,
    required this.tasks,
  });

  factory HrReport.fromJson(Map<String, dynamic> json) {
    final engagement = json['engagement'] as Map<String, dynamic>;
    return HrReport(
      joined: engagement['joined'] as int,
      active: engagement['active'] as int,
      played: engagement['played'] as int,
      playedShare: (engagement['playedShare'] as num).toDouble(),
      days: [
        for (final day in json['days'] as List<dynamic>)
          (
            dayIndex: (day as Map<String, dynamic>)['dayIndex'] as int,
            done: day['done'] as int,
            total: day['total'] as int,
            share: (day['share'] as num).toDouble(),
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
    );
  }

  final int joined;
  final int active;
  final int played;
  final double playedShare;
  final List<({int dayIndex, int done, int total, double share})> days;
  final List<({int dayIndex, String title, int done, int likes})> tasks;
}
