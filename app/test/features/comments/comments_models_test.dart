import 'package:commandvibe/features/comments/data/comments_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CommentItem', () {
    test('should read a comment with who wrote it and who may delete it', () {
      final item = CommentItem.fromJson({
        'id': 'c1',
        'memberId': 'm1',
        'displayName': 'Олена',
        'avatar': 'av02',
        'text': 'Гарно!',
        'createdAt': '2026-12-02T08:00:00.000Z',
        'mine': true,
        'canDelete': true,
      });

      expect(item.id, 'c1');
      expect(item.text, 'Гарно!');
      expect(item.avatar, 'av02');
      expect(item.createdAt, DateTime.utc(2026, 12, 2, 8));
      expect(item.mine, isTrue);
      expect(item.canDelete, isTrue);
    });

    test('should read who may edit it and when it was edited', () {
      final item = CommentItem.fromJson({
        'id': 'c3',
        'memberId': 'm1',
        'displayName': 'Олена',
        'text': 'Виправлено',
        'createdAt': '2026-12-02T08:00:00.000Z',
        'editedAt': '2026-12-02T09:30:00.000Z',
        'mine': true,
        'canEdit': true,
        'canDelete': true,
      });

      expect(item.canEdit, isTrue);
      expect(item.editedAt, DateTime.utc(2026, 12, 2, 9, 30));
    });

    test('should treat a comment from an older server as not editable', () {
      final item = CommentItem.fromJson({
        'id': 'c4',
        'memberId': 'm1',
        'displayName': 'Олена',
        'text': 'старий',
        'createdAt': '2026-12-02T08:00:00.000Z',
        'mine': true,
        'canDelete': true,
      });

      expect(item.canEdit, isFalse);
      expect(item.editedAt, isNull);
    });

    test('should accept a comment without an avatar', () {
      final item = CommentItem.fromJson({
        'id': 'c2',
        'memberId': 'm2',
        'displayName': 'Taras',
        'text': 'ok',
        'createdAt': '2026-12-02T08:00:00.000Z',
        'mine': false,
        'canDelete': false,
      });

      expect(item.avatar, isNull);
      expect(item.canDelete, isFalse);
    });
  });
}
