import { dayMs } from './points-engine';

/** Days in a row, each done on its own day, that earn one joker (design 9, "jokers for streaks"). */
export const jokerStreakLength = 3;

export interface JokerEarningsInput {
  /** The member's visible photos; `submittedAt` is the first upload. */
  photos: { dayIndex: number; submittedAt: Date }[];
  /** Days the member skipped with a joker: they neither count nor break the run. */
  skips: number[];
  /** When each opened day's door really opened. */
  openedAt: ReadonlyMap<number, Date>;
  now: Date;
}

/** Jokers earned so far and the length of the run toward the next; recomputed, never kept. */
export function earnedJokers(input: JokerEarningsInput): { earned: number; run: number } {
  const sent = new Map(input.photos.map((photo) => [photo.dayIndex, photo.submittedAt]));
  const skipped = new Set(input.skips);
  let run = 0;
  let earned = 0;
  for (const [dayIndex, opened] of [...input.openedAt].sort(([a], [b]) => a - b)) {
    const dayEnds = opened.getTime() + dayMs;
    const submittedAt = sent.get(dayIndex);
    if (submittedAt && submittedAt.getTime() <= dayEnds) {
      run++;
      if (run === jokerStreakLength) {
        earned++;
        run = 0;
      }
    } else if (!skipped.has(dayIndex) && input.now.getTime() > dayEnds) {
      run = 0;
    }
  }
  return { earned, run };
}
