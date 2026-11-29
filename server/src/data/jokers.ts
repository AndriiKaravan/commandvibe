import { Member } from './models';

export type JokerUse = { dayIndex: number; kind: 'skip' | 'double' };
export type JokerLedger = NonNullable<Member['jokers']>;
export type SpendResult = 'spent' | 'none' | 'day_used';

const empty: JokerLedger = { used: [], given: 0, received: 0 };

/** Unspent jokers: [earned] is recomputed from the photos; the ledger keeps what moved. */
export function jokerBalance(earned: number, ledger: JokerLedger | undefined): number {
  const { used, given, received } = ledger ?? empty;
  return earned + received - given - used.length;
}

/** The ledger after spending one joker, or why it cannot be spent; shared by every store. */
export function nextJokerSpend(
  ledger: JokerLedger | undefined,
  earned: number,
  use: JokerUse,
): { result: 'spent'; ledger: JokerLedger } | { result: Exclude<SpendResult, 'spent'> } {
  const current = ledger ?? empty;
  if (current.used.some((item) => item.dayIndex === use.dayIndex)) {
    return { result: 'day_used' };
  }
  if (jokerBalance(earned, current) < 1) {
    return { result: 'none' };
  }
  return { result: 'spent', ledger: { ...current, used: [...current.used, use] } };
}

export const ledgerOf = (member: Pick<Member, 'jokers'> | undefined): JokerLedger => member?.jokers ?? empty;
