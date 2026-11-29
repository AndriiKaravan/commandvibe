import 'package:commandvibe/features/progress/data/progress_models.dart';
import 'package:flutter_test/flutter_test.dart';

GameProgress _progress(List<bool?> mine) => GameProgress(
  days: [
    for (var i = 0; i < mine.length; i++)
      DayProgress(dayIndex: i, done: 1, total: 5, mine: mine[i]),
  ],
  currentDay: mine.length - 1,
  serverTime: DateTime.utc(2026, 12, 5),
);

void main() {
  group('hasThreeDayStreak', () {
    test('should see three days in a row anywhere in the game', () {
      expect(_progress([true, true, true]).hasThreeDayStreak, isTrue);
      expect(
        _progress([false, true, true, true, false]).hasThreeDayStreak,
        isTrue,
      );
    });

    test('should not count gaps or a viewer who does not play', () {
      expect(_progress([true, true, false, true]).hasThreeDayStreak, isFalse);
      expect(_progress([null, null, null]).hasThreeDayStreak, isFalse);
    });
  });
}
