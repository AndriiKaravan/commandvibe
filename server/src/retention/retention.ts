import { addDays, zonedToUtc } from '../game/game-time';
import { Group } from '../data/models';

/** How long an organizer's deletion request can still be cancelled. */
export const deletionGraceMs = 24 * 60 * 60 * 1000;

/** Days the data of a finished game is kept before it is erased. */
export const retentionDays = 30;

/** The instant the group's data is erased: [retentionDays] after the last game day ended; undefined without a game. */
export function autoDeleteAt(group: Group): Date | undefined {
  const game = group.game;
  return game ? zonedToUtc(addDays(game.startDate, game.days + retentionDays), '00:00', group.timezone) : undefined;
}

/** Days before the erase at which the organizer is warned. */
export const warningDays = [7, 1] as const;

/** Mid-morning local time, so the push and the chat message fall outside the quiet hours. */
export function warningAt(group: Group, daysBefore: number): Date | undefined {
  const game = group.game;
  return game
    ? zonedToUtc(addDays(game.startDate, game.days + retentionDays - daysBefore), '10:00', group.timezone)
    : undefined;
}
