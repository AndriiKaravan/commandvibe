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

/// One photo of the day on the TV; [photoUrl] only once the room may see it in full.
@immutable
class ScreenPhoto {
  const ScreenPhoto({
    required this.displayName,
    required this.blurUrl,
    required this.width,
    required this.height,
    this.photoUrl,
  });

  factory ScreenPhoto.fromJson(Map<String, dynamic> json, Uri base) =>
      ScreenPhoto(
        displayName: json['displayName'] as String,
        blurUrl: base.resolve(json['blurUrl'] as String),
        photoUrl: json['photoUrl'] == null
            ? null
            : base.resolve(json['photoUrl'] as String),
        width: json['width'] as int,
        height: json['height'] as int,
      );

  final String displayName;
  final Uri blurUrl;
  final Uri? photoUrl;
  final int width;
  final int height;
}

/// What the meeting room's TV shows: today, how far the group got, the leaders.
@immutable
class ScreenData {
  const ScreenData({
    required this.groupName,
    required this.today,
    required this.leaders,
    this.progress,
    this.photos = const [],
    this.nextDayAt,
  });

  /// [base] resolves the photo links, which the server sends relative to itself.
  factory ScreenData.fromJson(Map<String, dynamic> json, {Uri? base}) =>
      ScreenData(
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
        photos: [
          for (final photo in json['photos'] as List<dynamic>? ?? const [])
            ScreenPhoto.fromJson(photo as Map<String, dynamic>, base ?? Uri()),
        ],
        nextDayAt: json['nextDayAt'] == null
            ? null
            : DateTime.parse(json['nextDayAt'] as String),
      );

  final String groupName;
  final Today today;
  final ({int done, int total})? progress;
  final List<ScreenLeader> leaders;
  final List<ScreenPhoto> photos;
  final DateTime? nextDayAt;
}
