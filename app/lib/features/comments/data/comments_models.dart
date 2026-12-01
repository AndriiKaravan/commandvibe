import 'package:flutter/foundation.dart';

@immutable
class CommentItem {
  const CommentItem({
    required this.id,
    required this.memberId,
    required this.displayName,
    required this.text,
    required this.createdAt,
    required this.mine,
    required this.canEdit,
    required this.canDelete,
    this.avatar,
    this.editedAt,
  });

  factory CommentItem.fromJson(Map<String, dynamic> json) => CommentItem(
    id: json['id'] as String,
    memberId: json['memberId'] as String,
    displayName: json['displayName'] as String,
    avatar: json['avatar'] as String?,
    text: json['text'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String),
    editedAt: switch (json['editedAt']) {
      final String value => DateTime.parse(value),
      _ => null,
    },
    mine: json['mine'] as bool,
    canEdit: json['canEdit'] as bool? ?? false,
    canDelete: json['canDelete'] as bool,
  );

  final String id;
  final String memberId;
  final String displayName;
  final String? avatar;
  final String text;
  final DateTime createdAt;

  /// Set once the writer has changed the text.
  final DateTime? editedAt;
  final bool mine;

  /// Only the writer edits; the organizer may delete but not rewrite.
  final bool canEdit;
  final bool canDelete;
}
