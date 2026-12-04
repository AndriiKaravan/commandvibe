import 'dart:async';

import 'package:commandvibe/core/api/api_exception.dart';
import 'package:commandvibe/features/comments/data/comments_repository.dart';
import 'package:commandvibe/features/groups/data/groups_repository.dart';
import 'package:commandvibe/features/photos/data/photos_models.dart';
import 'package:commandvibe/features/photos/data/photos_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:ks_core/ks_core.dart';

/// The organizer's open complaints, live over the organizer topic.
///
/// [comments] and [groups] are needed only where the organizer acts on a
/// reported comment or a blocked member; the "Reports (N)" button only counts.
class ComplaintsViewModel extends ChangeNotifier {
  ComplaintsViewModel(
    this._repository,
    this._realtime, {
    required this.groupId,
    CommentsRepository? comments,
    GroupsRepository? groups,
  }) : _comments = comments,
       _groups = groups;

  final PhotosRepository _repository;
  final CommentsRepository? _comments;
  final GroupsRepository? _groups;
  final RealtimeClient _realtime;
  final String groupId;

  final List<StreamSubscription<void>> _listeners = [];
  RealtimeSubscription? _subscription;
  ComplaintsQueue _queue = const ComplaintsQueue();
  bool _loaded = false;
  bool _loadFailed = false;
  bool _disposed = false;

  ComplaintsQueue get queue => _queue;
  List<ComplaintItem> get items => _queue.photos;
  int get count => _queue.count;
  bool get loaded => _loaded;
  bool get loadFailed => _loadFailed;

  void start() {
    final subscription = _subscription = _realtime.subscribe('org:$groupId');
    _listeners
      ..add(subscription.resyncs.listen((_) => load()))
      ..add(
        subscription.events
            .where((event) => event.type == 'complaint.created')
            .listen((_) => load()),
      );
  }

  Future<void> load() async {
    try {
      final queue = await _repository.complaints(groupId);
      if (_disposed) {
        return;
      }
      _queue = queue;
      _loadFailed = false;
      _loaded = true;
    } on ApiException {
      _loadFailed = true;
    } on NetworkException {
      _loadFailed = true;
    }
    if (!_disposed) {
      notifyListeners();
    }
  }

  Future<void> hide(ComplaintItem item) => _act(
    () => _repository.setHidden(groupId, item.dayIndex, item.memberId, true),
  );

  Future<void> dismiss(ComplaintItem item) =>
      _act(() => _repository.dismiss(groupId, item.dayIndex, item.memberId));

  Future<void> deleteComment(CommentReportItem item) => _act(
    () async => _comments?.delete(
      groupId,
      item.dayIndex,
      item.photoAuthorId,
      item.commentId,
    ),
  );

  Future<void> dismissComment(CommentReportItem item) =>
      _act(() => _repository.dismissComment(groupId, item.commentId));

  Future<void> removeMember(MemberReportItem item) =>
      _act(() async => _groups?.remove(groupId, item.memberId));

  Future<void> dismissMember(MemberReportItem item) =>
      _act(() => _repository.dismissMember(groupId, item.memberId));

  Future<void> _act(Future<void> Function() action) async {
    try {
      await action();
    } on ApiException {
      // Reloaded below: a refused action simply leaves the list as the server has it.
    } on NetworkException {
      // Same.
    }
    await load();
  }

  @override
  void dispose() {
    _disposed = true;
    for (final listener in _listeners) {
      listener.cancel();
    }
    _subscription?.cancel();
    super.dispose();
  }
}
