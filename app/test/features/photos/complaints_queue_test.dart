import 'package:commandvibe/features/photos/data/photos_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ComplaintsQueue', () {
    test('should read photo, comment and member reports', () {
      final queue = ComplaintsQueue.fromJson({
        'items': [
          {
            'dayIndex': 2,
            'memberId': 'p1',
            'displayName': 'Ira',
            'reasons': {'inappropriate': 1, 'not_task': 0, 'other': 0},
            'complainers': [
              {'memberId': 'm2', 'displayName': 'Taras'},
            ],
            'firstAt': '2026-12-04T08:00:00.000Z',
            'hidden': false,
          },
        ],
        'comments': [
          {
            'commentId': 'k1',
            'dayIndex': 1,
            'photoAuthorId': 'p1',
            'memberId': 'w1',
            'displayName': 'Olena',
            'text': 'rude',
            'reasons': {'inappropriate': 2, 'not_task': 0, 'other': 1},
            'reporters': [
              {'memberId': 'm2', 'displayName': 'Taras'},
            ],
            'firstAt': '2026-12-04T09:00:00.000Z',
          },
        ],
        'members': [
          {
            'memberId': 'b1',
            'displayName': 'Petro',
            'reporters': [
              {'memberId': 'm2', 'displayName': 'Taras'},
            ],
            'firstAt': '2026-12-04T10:00:00.000Z',
          },
        ],
      });

      expect(queue.photos.single.memberId, 'p1');
      final comment = queue.comments.single;
      expect(
        (comment.commentId, comment.dayIndex, comment.photoAuthorId),
        ('k1', 1, 'p1'),
      );
      expect(
        (comment.displayName, comment.text, comment.count),
        ('Olena', 'rude', 3),
      );
      expect(comment.reporters.single.displayName, 'Taras');
      expect(queue.members.single.displayName, 'Petro');
      expect(queue.members.single.reporters.single.memberId, 'm2');
      expect(queue.count, 3);
    });

    test('should read a server without comment and member reports', () {
      final queue = ComplaintsQueue.fromJson({'items': <Object>[]});

      expect(queue.comments, isEmpty);
      expect(queue.members, isEmpty);
      expect(queue.count, 0);
    });
  });
}
