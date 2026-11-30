import 'package:flutter/foundation.dart';

enum NotificationKind {
  dayOpened('day_opened'),
  photosRevealed('photos_revealed'),
  myTurn('my_turn'),
  reminder('reminder'),
  comment('comment'),
  likes('likes'),
  pendingMember('pending_member'),
  complaint('complaint'),
  retentionWarning('retention_warning'),
  santaDrawn('santa_drawn'),
  santaHint('santa_hint'),
  santaTooFew('santa_too_few'),
  santaCancelled('santa_cancelled'),
  nudge('nudge'),
  newGame('new_game'),
  unknown('');

  const NotificationKind(this.wireName);

  final String wireName;

  /// A kind this build does not know yet reads as [unknown], so a newer server cannot break the list.
  static NotificationKind fromWire(Object? name) => values.firstWhere(
    (kind) => kind.wireName == name && kind != unknown,
    orElse: () => unknown,
  );
}

@immutable
class AppNotification {
  const AppNotification({
    required this.id,
    required this.kind,
    required this.createdAt,
    required this.read,
    this.dayIndex,
    this.actorName,
    this.count,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) =>
      AppNotification(
        id: json['id'] as String,
        kind: NotificationKind.fromWire(json['kind']),
        dayIndex: json['dayIndex'] as int?,
        actorName: json['actorName'] as String?,
        count: json['count'] as int?,
        createdAt: DateTime.parse(json['createdAt'] as String),
        read: json['read'] as bool,
      );

  final String id;
  final NotificationKind kind;
  final int? dayIndex;
  final String? actorName;
  final int? count;
  final DateTime createdAt;
  final bool read;
}

@immutable
class NotificationsPage {
  const NotificationsPage({required this.items, required this.unread});

  factory NotificationsPage.fromJson(Map<String, dynamic> json) =>
      NotificationsPage(
        items: [
          for (final item in json['items'] as List<dynamic>)
            AppNotification.fromJson(item as Map<String, dynamic>),
        ],
        unread: json['unread'] as int,
      );

  final List<AppNotification> items;
  final int unread;
}

/// What a member wants to be told about; an organizer who does not play has nothing to switch.
@immutable
class NotificationSettings {
  const NotificationSettings({
    required this.tasks,
    required this.social,
    required this.playing,
    this.telegramLinked = false,
  });

  factory NotificationSettings.fromJson(Map<String, dynamic> json) =>
      NotificationSettings(
        tasks: json['tasks'] as bool,
        social: json['social'] as bool,
        playing: json['playing'] as bool,
        telegramLinked: json['telegramLinked'] as bool? ?? false,
      );

  final bool tasks;
  final bool social;
  final bool playing;

  /// Whether personal news also goes to the person's private chat with the bot.
  final bool telegramLinked;
}
