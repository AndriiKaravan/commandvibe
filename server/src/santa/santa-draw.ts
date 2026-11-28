import { UnprocessableEntityException } from '@nestjs/common';
import { SantaEntry } from '../data/models';

/** The smallest Secret Santa: with two, each would know who gives to them. */
export const minSantaParticipants = 3;

/**
 * Who gives to whom: a shuffled ring, each giving to the next. A ring means nobody draws
 * themselves and, from three people up, no two give to each other.
 */
export function drawCycle(memberIds: string[], random: () => number): Map<string, string> {
  if (memberIds.length < minSantaParticipants) {
    throw new UnprocessableEntityException('santa_too_few');
  }
  const ring = [...memberIds];
  for (let i = ring.length - 1; i > 0; i--) {
    const j = Math.floor(random() * (i + 1));
    [ring[i], ring[j]] = [ring[j], ring[i]];
  }
  return new Map(ring.map((giver, i) => [giver, ring[(i + 1) % ring.length]]));
}

/** The receiver changes that keep the ring closed once [memberId] leaves after the draw. */
export function withoutMember(
  entries: SantaEntry[],
  memberId: string,
): { giver: string; receiver: string | undefined }[] {
  const leaving = entries.find((entry) => entry.memberId === memberId);
  const giver = entries.find((entry) => entry.receiverMemberId === memberId && entry.memberId !== memberId);
  if (!leaving?.receiverMemberId || !giver) {
    return [];
  }
  const next = leaving.receiverMemberId;
  return [{ giver: giver.memberId, receiver: next === giver.memberId ? undefined : next }];
}
