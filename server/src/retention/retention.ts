import { addDays, localDate, zonedToUtc } from '../game/game-time';
import { Group } from '../data/models';

/** How long an organizer's deletion request can still be cancelled. */
export const deletionGraceMs = 24 * 60 * 60 * 1000;

/** Days the data of a finished game is kept before it is erased. */
export const retentionDays = 30;

/** The local date the retention days count from: the end of the game, or the day a never-started draft was made. */
function retentionStart(group: Group): string | undefined {
  if (group.game) {
    return addDays(group.game.startDate, group.game.days);
  }
  return group.status === 'draft' ? localDate(group.createdAt, group.timezone) : undefined;
}

/** The instant the group's data is erased: [retentionDays] after the last game day ended, or after a draft was made. */
export function autoDeleteAt(group: Group): Date | undefined {
  const start = retentionStart(group);
  return start ? zonedToUtc(addDays(start, retentionDays), '00:00', group.timezone) : undefined;
}

/** Days before the erase at which the organizer is warned. */
export const warningDays = [7, 1] as const;

/** Mid-morning local time, so the push and the chat message fall outside the quiet hours. */
export function warningAt(group: Group, daysBefore: number): Date | undefined {
  const start = retentionStart(group);
  return start ? zonedToUtc(addDays(start, retentionDays - daysBefore), '10:00', group.timezone) : undefined;
}

const day = 24 * 60 * 60 * 1000;

/** The shortest time the organizer gets after the last warning, even when the ticks ran late. */
const lastNoticeMs = 12 * 60 * 60 * 1000;

const later = (...dates: Date[]): Date => new Date(Math.max(...dates.map((d) => d.getTime())));

/** When the one-day warning goes out: never sooner than 6 days after the first warning. */
export function lastWarningAt(group: Group): Date | undefined {
  const first = group.retention?.reminded7;
  const scheduled = warningAt(group, 1);
  return first && scheduled ? later(scheduled, new Date(first.getTime() + 6 * day)) : undefined;
}

/** The erase date people are told once the first warning went out; later warnings only move it later. */
export function announcedEraseAt(group: Group): Date | undefined {
  const { reminded7, reminded1 } = group.retention ?? {};
  const scheduled = autoDeleteAt(group);
  if (!reminded7 || !scheduled) {
    return undefined;
  }
  const floors = [scheduled, new Date(reminded7.getTime() + 7 * day)];
  return later(...(reminded1 ? [...floors, new Date(reminded1.getTime() + lastNoticeMs)] : floors));
}

/**
 * The instant the data is actually erased: the later of [autoDeleteAt] and 7 days after the first
 * warning. Undefined until both warnings went out, so nobody loses a group unwarned.
 */
export function eraseAt(group: Group): Date | undefined {
  return group.retention?.reminded1 ? announcedEraseAt(group) : undefined;
}

/**
 * When the retention runner must look at the group again: the next warning or the erase.
 * Undefined while a game runs; finishing it sets the first check.
 */
export function nextRetentionCheck(group: Group): Date | undefined {
  if (group.status === 'active') {
    return undefined;
  }
  const { reminded7, reminded1 } = group.retention ?? {};
  if (!reminded7) {
    return warningAt(group, 7);
  }
  return reminded1 ? eraseAt(group) : lastWarningAt(group);
}
