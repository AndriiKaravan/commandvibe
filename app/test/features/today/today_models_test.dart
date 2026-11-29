import 'package:commandvibe/features/calendar/data/calendar_models.dart';
import 'package:commandvibe/features/today/data/today_models.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _day(Map<String, dynamic> extra) => {
  'dayIndex': 0,
  'date': '2026-12-01',
  'opensAt': '2026-12-01T07:00:00.000Z',
  'state': 'voting',
  ...extra,
};

void main() {
  group('TodayDay', () {
    test(
      'should read a running vote with my card and the cards by category',
      () {
        final day = TodayDay.fromJson(
          _day({
            'vote': {
              'options': [
                {
                  'dayIndex': 0,
                  'categories': ['home', 'kids'],
                  'custom': false,
                },
                {'dayIndex': 4, 'categories': <String>[], 'custom': true},
                {
                  'dayIndex': 6,
                  'categories': ['winter'],
                  'custom': false,
                },
              ],
              'deadlineAt': '2026-12-01T08:00:00.000Z',
              'total': 2,
              'myVote': 1,
            },
          }),
        );
        expect(day.day.state, DayState.voting);
        final vote = day.vote!;
        expect(vote.options[0].categories, [
          GameCategory.home,
          GameCategory.kids,
        ]);
        expect(vote.options[1].custom, isTrue);
        expect(vote.deadlineAt, DateTime.utc(2026, 12, 1, 8));
        expect(vote.myVote, 1);
        expect(vote.total, 2);
        expect(vote.isOver, isFalse);
      },
    );

    test('should read the result of a vote, a surprise and my pair', () {
      final day = TodayDay.fromJson(
        _day({
          'state': 'open',
          'vote': {
            'options': [
              {'dayIndex': 0, 'categories': <String>[], 'custom': true},
            ],
            'deadlineAt': '2026-12-01T08:00:00.000Z',
            'total': 3,
            'winnerIndex': 0,
            'counts': [3],
          },
          'surprise': {'doubleUntil': '2026-12-01T12:00:00.000Z'},
          'myPair': [
            {'memberId': 'm2', 'displayName': 'Taras', 'avatar': 'av01'},
          ],
        }),
      );
      expect(day.vote!.isOver, isTrue);
      expect(day.vote!.counts, [3]);
      expect(day.surprise!.waiting, isFalse);
      expect(day.surprise!.doubleUntil, DateTime.utc(2026, 12, 1, 12));
      expect(day.myPair.single.displayName, 'Taras');
      expect(day.myPair.single.avatar, 'av01');
    });

    test(
      'should read a surprise that is still hidden and a day without extras',
      () {
        expect(
          TodayDay.fromJson(
            _day({
              'state': 'closed',
              'surprise': {'waiting': true},
            }),
          ).surprise!.waiting,
          isTrue,
        );
        final plain = TodayDay.fromJson(_day({'state': 'open'}));
        expect(plain.vote, isNull);
        expect(plain.surprise, isNull);
        expect(plain.myPair, isEmpty);
      },
    );
  });
}
