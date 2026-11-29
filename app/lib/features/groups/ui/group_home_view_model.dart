import 'dart:async';

import 'package:commandvibe/core/api/api_exception.dart';
import 'package:commandvibe/features/groups/data/groups_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:ks_core/ks_core.dart';

/// The group's home for P1: who is in, live; the game screens replace it in P4.
class GroupHomeViewModel extends ChangeNotifier {
  GroupHomeViewModel(
    this._repository,
    this._realtime, {
    required this.groupId,
    required this.isOwner,
  });

  final GroupsRepository _repository;
  final RealtimeClient _realtime;
  final String groupId;
  final bool isOwner;

  final List<RealtimeSubscription> _subscriptions = [];
  final List<StreamSubscription<void>> _listeners = [];
  List<GroupMember> _members = const [];
  String _groupName = '';
  bool _likesCountOnly = false;
  bool _viewerNames = true;
  bool _cameraOnly = false;
  String _language = 'uk';

  /// What the server writes to the group in.
  String get language => _language;

  /// Shows the new language at once and rolls it back when the server refuses.
  Future<void> setLanguage(String value) async {
    final before = _language;
    _language = value;
    notifyListeners();
    await _guard(() => _repository.setLanguage(groupId, value));
    if (_loadFailed || _revoked) {
      _language = before;
      notifyListeners();
    }
  }

  DateTime? _deletionAt;
  bool _revoked = false;
  bool _loadFailed = false;
  bool _disposed = false;

  List<GroupMember> get members => _members;
  List<GroupMember> get active => _members.where((m) => !m.isPending).toList();
  List<GroupMember> get pending => _members.where((m) => m.isPending).toList();
  String get groupName => _groupName;

  /// Whether likes show only their count; the organizer can switch it.
  bool get likesCountOnly => _likesCountOnly;
  bool get viewerNames => _viewerNames;
  bool get cameraOnly => _cameraOnly;

  /// When the group is erased, if the organizer asked for it; shown to everyone.
  DateTime? get deletionAt => _deletionAt;

  /// True when the server took this member's access away; the view signs out.
  bool get revoked => _revoked;

  /// True when the last load failed for a reason other than lost access (e.g. offline).
  bool get loadFailed => _loadFailed;

  void start() {
    _follow('group:$groupId');
    if (isOwner) {
      _follow('org:$groupId');
    }
  }

  Future<void> approve(String memberId) => _guard(() async {
    await _repository.approve(groupId, memberId);
    await _load();
  });

  Future<void> remove(String memberId) => _guard(() async {
    await _repository.remove(groupId, memberId);
    await _load();
  });

  void _follow(String topic) {
    final subscription = _realtime.subscribe(topic);
    _subscriptions.add(subscription);
    // Data is read on resyncs, so nothing published while offline is missed.
    _listeners
      ..add(subscription.resyncs.listen((_) => _reload()))
      ..add(subscription.events.listen((_) => _reload()));
    subscription.status.addListener(() => _onStatus(subscription));
  }

  void _onStatus(RealtimeSubscription subscription) {
    if (subscription.status.value == RealtimeSubscriptionStatus.denied &&
        subscription.deniedReason == 'revoked') {
      _revoked = true;
      notifyListeners();
    }
  }

  Future<void> _reload() => _guard(_load);

  /// Shows the switch at once and rolls it back when the server refuses.
  Future<void> setLikesCountOnly(bool value) async {
    final before = _likesCountOnly;
    _likesCountOnly = value;
    notifyListeners();
    await _guard(() => _repository.setLikesCountOnly(groupId, value));
    if (_loadFailed || _revoked) {
      _likesCountOnly = before;
      notifyListeners();
    }
  }

  /// Shows the switch at once and rolls it back when the server refuses.
  Future<void> setViewerNames(bool value) async {
    final before = _viewerNames;
    _viewerNames = value;
    notifyListeners();
    await _guard(() => _repository.setViewerNames(groupId, value));
    if (_loadFailed || _revoked) {
      _viewerNames = before;
      notifyListeners();
    }
  }

  /// Shows the switch at once and rolls it back when the server refuses.
  Future<void> setCameraOnly(bool value) async {
    final before = _cameraOnly;
    _cameraOnly = value;
    notifyListeners();
    await _guard(() => _repository.setCameraOnly(groupId, value));
    if (_loadFailed || _revoked) {
      _cameraOnly = before;
      notifyListeners();
    }
  }

  /// Reads the group again, e.g. after the member's own avatar changed.
  Future<void> reload() => _reload();

  /// Runs [action]; a refused session or group becomes [revoked], other failures [loadFailed].
  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
      _loadFailed = false;
    } on ApiException catch (error) {
      if (error.statusCode == 401 ||
          error.statusCode == 403 ||
          error.statusCode == 404) {
        _revoked = true;
      } else {
        _loadFailed = true;
      }
    } on NetworkException {
      _loadFailed = true;
    }
    if (!_disposed) {
      notifyListeners();
    }
  }

  Future<void> _load() async {
    final results = await Future.wait([
      _repository.group(groupId),
      _repository.members(groupId),
    ]);
    if (_disposed) {
      return;
    }
    _groupName = (results[0] as GroupSummary).name;
    _likesCountOnly = (results[0] as GroupSummary).likesCountOnly;
    _viewerNames = (results[0] as GroupSummary).viewerNames;
    _cameraOnly = (results[0] as GroupSummary).cameraOnly;
    _language = (results[0] as GroupSummary).language;
    _deletionAt = (results[0] as GroupSummary).deletionAt;
    _members = results[1] as List<GroupMember>;
  }

  @override
  void dispose() {
    _disposed = true;
    for (final listener in _listeners) {
      listener.cancel();
    }
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    super.dispose();
  }
}
