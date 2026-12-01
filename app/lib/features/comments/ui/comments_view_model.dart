import 'package:commandvibe/core/api/api_exception.dart';
import 'package:commandvibe/core/realtime/live_loader.dart';
import 'package:commandvibe/features/comments/data/comments_models.dart';
import 'package:commandvibe/features/comments/data/comments_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:ks_core/ks_core.dart';

/// [gone]: the comment was deleted or the photo hid meanwhile, so there is nothing left to edit.
enum CommentError { empty, tooLong, failed, gone }

/// The same limit the server enforces, in characters (an emoji counts once).
const maxCommentLength = 500;

/// Comments under one photo, kept fresh over the group topic.
class CommentsViewModel extends ChangeNotifier {
  CommentsViewModel(
    this._repository,
    RealtimeClient realtime, {
    required this.groupId,
    required this.dayIndex,
    required this.authorMemberId,
  }) {
    _loader = LiveLoader<List<CommentItem>>(
      realtime,
      topic: 'group:$groupId',
      reloadOn: const {'comment.created', 'comment.edited', 'comment.deleted'},
      load: () => _repository.list(groupId, dayIndex, authorMemberId),
    )..addListener(notifyListeners);
  }

  final CommentsRepository _repository;
  final String groupId;
  final int dayIndex;
  final String authorMemberId;
  late final LiveLoader<List<CommentItem>> _loader;

  bool _sending = false;
  CommentError? _error;

  List<CommentItem> get items => _loader.value ?? const [];
  bool get isLoaded => _loader.isLoaded;
  bool get loadFailed => _loader.loadFailed;
  bool get sending => _sending;
  CommentError? get error => _error;

  void start() => _loader.start();

  /// True when the server accepted the comment; the field keeps the text otherwise.
  Future<bool> send(String raw) async {
    if (_sending) {
      return false;
    }
    final text = raw.trim();
    if (text.isEmpty) {
      _fail(CommentError.empty);
      return false;
    }
    if (text.runes.length > maxCommentLength) {
      _fail(CommentError.tooLong);
      return false;
    }
    _sending = true;
    _error = null;
    notifyListeners();
    try {
      await _repository.add(groupId, dayIndex, authorMemberId, text);
      await _loader.reload();
    } on ApiException {
      _error = CommentError.failed;
    } on NetworkException {
      _error = CommentError.failed;
    } on TypeError {
      _error = CommentError.failed;
    }
    _sending = false;
    notifyListeners();
    return _error == null;
  }

  /// Null when the server took the new text; otherwise why it did not.
  Future<CommentError?> edit(String commentId, String raw) async {
    final text = raw.trim();
    if (text.isEmpty) {
      return CommentError.empty;
    }
    if (text.runes.length > maxCommentLength) {
      return CommentError.tooLong;
    }
    try {
      await _repository.edit(
        groupId,
        dayIndex,
        authorMemberId,
        commentId,
        text,
      );
    } on ApiException catch (error) {
      if (error.statusCode == 403 || error.statusCode == 404) {
        await _loader.reload();
        return CommentError.gone;
      }
      return CommentError.failed;
    } on NetworkException {
      return CommentError.failed;
    } on TypeError {
      return CommentError.failed;
    }
    await _loader.reload();
    return null;
  }

  Future<void> delete(String commentId) async {
    try {
      await _repository.delete(groupId, dayIndex, authorMemberId, commentId);
      _error = null;
    } on ApiException {
      _error = CommentError.failed;
    } on NetworkException {
      _error = CommentError.failed;
    }
    await _loader.reload();
    notifyListeners();
  }

  void _fail(CommentError error) {
    _error = error;
    notifyListeners();
  }

  @override
  void dispose() {
    _loader.dispose();
    super.dispose();
  }
}
