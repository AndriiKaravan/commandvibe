import { BadRequestException } from '@nestjs/common';
import { Group, Prizes } from '../data/models';

export const maxPrizeName = 60;

/** What the viewer sees: the organizer always, members once the organizer shows them or the game ended. */
export type PrizesView = { showNow: boolean; hidden: true } | ({ hidden: false } & Prizes);

export function prizesView(group: Group, isOwner: boolean): PrizesView {
  const prizes = group.prizes ?? { places: [], showNow: false };
  // No prizes named yet: nothing to keep secret, so no "surprise" teaser either.
  if (group.prizes && !isOwner && !prizes.showNow && group.status !== 'finished') {
    return { showNow: false, hidden: true };
  }
  return { ...prizes, hidden: false };
}

/** Trimmed names; a blank place stays as '' so the places after it keep their rank, and trailing blanks go. */
export function parsePrizes(input: Record<string, unknown> | undefined): Prizes {
  const body = input ?? {};
  if (body.places !== undefined && (!Array.isArray(body.places) || body.places.length > 3)) {
    throw new BadRequestException('invalid_places');
  }
  const places = ((body.places as unknown[] | undefined) ?? []).map((place) => prizeName(place) ?? '');
  while (places.length > 0 && places[places.length - 1] === '') {
    places.pop();
  }
  return {
    places,
    ...optional('fastest', prizeName(body.fastest)),
    ...optional('popular', prizeName(body.popular)),
    ...optional('sympathy', prizeName(body.sympathy)),
    showNow: body.showNow === true,
  };
}

function prizeName(raw: unknown): string | undefined {
  if (raw === undefined || raw === null) {
    return undefined;
  }
  if (typeof raw !== 'string' || [...raw.trim()].length > maxPrizeName) {
    throw new BadRequestException('invalid_prize');
  }
  return raw.trim() || undefined;
}

const optional = <K extends string>(key: K, value: string | undefined): Partial<Record<K, string>> =>
  value === undefined ? {} : ({ [key]: value } as Record<K, string>);
