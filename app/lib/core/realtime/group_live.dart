import 'package:commandvibe/core/realtime/live_loader.dart';
import 'package:commandvibe/features/groups/data/groups_repository.dart';
import 'package:commandvibe/features/groups/ui/group_home_view_model.dart';
import 'package:commandvibe/features/notifications/data/notifications_models.dart';
import 'package:commandvibe/features/notifications/ui/owner_notification_watcher.dart';
import 'package:commandvibe/features/progress/data/progress_models.dart';
import 'package:commandvibe/features/standings/data/standings_models.dart';
import 'package:flutter/widgets.dart';
import 'package:ks_core/ks_core.dart';

/// The group-wide values several tabs show, read once and shared: the group, progress, standings and notifications.
///
/// One set of loaders per group keeps a photo event from costing one read per open tab.
class GroupLive {
  GroupLive(
    RealtimeClient realtime, {
    required this.groupId,
    required Future<GameProgress> Function() loadProgress,
    required Future<Standings> Function() loadStandings,
    required Future<NotificationsPage> Function() loadNotifications,
    required Future<GroupSummary> Function() loadGroup,
    required this.onRevoked,
    this.isOwner = false,
    this.home,
  }) : _realtime = realtime,
       progress = LiveLoader<GameProgress>(
         realtime,
         topic: 'group:$groupId',
         reloadOn: _progressEvents,
         load: loadProgress,
       ),
       standings = LiveLoader<Standings>(
         realtime,
         topic: 'group:$groupId',
         reloadOn: _standingsEvents,
         load: loadStandings,
       ),
       notifications = LiveLoader<NotificationsPage>(
         realtime,
         topic: 'group:$groupId',
         reloadOn: notificationEvents,
         load: loadNotifications,
       ),
       group = LiveLoader<GroupSummary>(
         realtime,
         topic: 'group:$groupId',
         reloadOn: groupEvents,
         load: loadGroup,
       ) {
    group.addListener(_checkRevoked);
    progress.addListener(_checkRevoked);
    standings.addListener(_checkRevoked);
    notifications.addListener(_checkRevoked);
  }

  /// Progress counts who did the day; likes and comments do not change it.
  static const _progressEvents = {
    ...submissionEvents,
    ...membershipEvents,
    'day.opened',
    'game.finished',
  };

  /// Points also depend on likes.
  static const _standingsEvents = {..._progressEvents, ...likeEvents};

  /// Name, deletion request and erase date; a deleted group answers 404 and so revokes.
  final LiveLoader<GroupSummary> group;
  final LiveLoader<GameProgress> progress;
  final LiveLoader<Standings> standings;
  final LiveLoader<NotificationsPage> notifications;
  final String groupId;
  final bool isOwner;

  /// The members and settings of the group, read once for the profile and the organizer's panel alike;
  /// absent where a test does not need it.
  final GroupHomeViewModel? home;
  final RealtimeClient _realtime;
  OwnerNotificationWatcher? _ownerWatcher;

  /// Called once, when the server starts refusing this member's reads.
  final VoidCallback onRevoked;

  bool _reported = false;

  void start() {
    group.start();
    progress.start();
    standings.start();
    notifications.start();
    if (isOwner) {
      _ownerWatcher = OwnerNotificationWatcher(
        _realtime,
        groupId: groupId,
        onChange: notifications.reload,
      );
    }
  }

  void _checkRevoked() {
    if (!_reported &&
        (group.revoked ||
            progress.revoked ||
            standings.revoked ||
            notifications.revoked)) {
      _reported = true;
      onRevoked();
    }
  }

  void dispose() {
    group.dispose();
    progress.dispose();
    standings.dispose();
    notifications.dispose();
    _ownerWatcher?.dispose();
    home?.dispose();
  }

  /// The loaders of the group whose tabs [context] belongs to.
  static GroupLive of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<GroupLiveScope>()!.live;
}

class GroupLiveScope extends InheritedWidget {
  const GroupLiveScope({super.key, required this.live, required super.child});

  final GroupLive live;

  @override
  bool updateShouldNotify(GroupLiveScope oldWidget) => live != oldWidget.live;
}
