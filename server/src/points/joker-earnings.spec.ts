import { dayMs } from './points-engine';
import { earnedJokers, jokerStreakLength } from './joker-earnings';

const day0 = new Date('2026-12-01T07:00:00Z');
const openedAt = (days: number) =>
  new Map(Array.from({ length: days }, (_, index) => [index, new Date(day0.getTime() + index * dayMs)]));
const onTime = (dayIndex: number) => ({ dayIndex, submittedAt: new Date(day0.getTime() + dayIndex * dayMs + 60_000) });
const late = (dayIndex: number) => ({ dayIndex, submittedAt: new Date(day0.getTime() + (dayIndex + 2) * dayMs) });
const endOf = (days: number) => new Date(day0.getTime() + days * dayMs + 1);

describe('earnedJokers', () => {
  it('should give one joker for every three days in a row done on their day', () => {
    expect(jokerStreakLength).toBe(3);
    const photos = [0, 1, 2, 3, 4, 5, 6].map(onTime);
    expect(earnedJokers({ photos, skips: [], openedAt: openedAt(7), now: endOf(7) })).toMatchObject({ earned: 2 });
  });

  it('should start counting again after a missed or late day', () => {
    const photos = [onTime(0), onTime(1), late(2), onTime(3), onTime(4)];
    expect(earnedJokers({ photos, skips: [], openedAt: openedAt(6), now: endOf(6) })).toMatchObject({ earned: 0 });
    expect(
      earnedJokers({
        photos: [onTime(0), onTime(2), onTime(3), onTime(4)],
        skips: [],
        openedAt: openedAt(5),
        now: endOf(5),
      }),
    ).toMatchObject({ earned: 1 });
  });

  it('should not break the run on today, which can still be done, or on a skipped day', () => {
    const now = new Date(day0.getTime() + 2 * dayMs + 3600_000);
    expect(earnedJokers({ photos: [onTime(0), onTime(1)], skips: [], openedAt: openedAt(3), now })).toMatchObject({
      earned: 0,
    });
    expect(
      earnedJokers({ photos: [onTime(0), onTime(2), onTime(3)], skips: [1], openedAt: openedAt(4), now: endOf(4) }),
    ).toMatchObject({ earned: 1 });
  });

  it('should ignore photos of days that have not opened', () => {
    expect(
      earnedJokers({ photos: [onTime(0), onTime(1), onTime(2)], skips: [], openedAt: openedAt(2), now: endOf(2) }),
    ).toMatchObject({ earned: 0 });
  });
});
