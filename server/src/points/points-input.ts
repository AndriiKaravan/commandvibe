import { Cell, Like, Member, Submission } from '../data/models';
import { PointsInput } from './points-engine';

/** What the points of a group depend on, from what is stored; the rating and the game read it alike. */
export function pointsInputOf(members: Member[], cells: Cell[], submissions: Submission[], likes: Like[]): PointsInput {
  const players = members.filter((member) => member.status === 'active');
  return {
    players,
    submissions,
    // From when the door really opened: a roulette day waits up to hours for its pick.
    opensAt: new Map(cells.map((cell) => [cell.dayIndex, cell.openedAt ?? cell.opensAt])),
    likes,
    doubleUntil: new Map(
      cells.flatMap((cell) => (cell.doubleUntil ? [[cell.dayIndex, cell.doubleUntil] as const] : [])),
    ),
    doubles: jokerDays(players, 'double'),
    skips: jokerDays(players, 'skip'),
  };
}

function jokerDays(players: Member[], kind: 'skip' | 'double'): { memberId: string; dayIndex: number }[] {
  return players.flatMap((player) =>
    (player.jokers?.used ?? [])
      .filter((item) => item.kind === kind)
      .map((item) => ({ memberId: player.id, dayIndex: item.dayIndex })),
  );
}
