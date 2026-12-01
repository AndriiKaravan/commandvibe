import { randomBytes } from 'node:crypto';
import { hashToken, safeEqual } from '../common/tokens';

const alphabet = 'abcdefghjkmnpqrstuvwxyz23456789';

/** A short one-time secret; the code a person types is `<groupId>-<secret>`. */
export function newLinkSecret(length = 8): string {
  const bytes = randomBytes(length);
  return Array.from(bytes, (byte) => alphabet[byte % alphabet.length]).join('');
}

export const linkCodeOf = (groupId: string, secret: string): string => `${groupId}-${secret}`;
export const hashLinkSecret = (secret: string): string => hashToken(secret);

/** Splits a typed code at its last dash; group ids contain none. */
export function parseLinkCode(typed: string): { groupId: string; secret: string } | undefined {
  // A phone keyboard may capitalise what was typed; ids and secrets are lower case.
  const code = typed.toLowerCase();
  const at = code.lastIndexOf('-');
  const groupId = code.slice(0, at);
  const secret = code.slice(at + 1);
  return at > 0 && /^[A-Za-z0-9_]{1,64}$/.test(groupId) && /^[a-z0-9]{4,32}$/.test(secret)
    ? { groupId, secret }
    : undefined;
}

export const secretMatches = (secret: string, storedHash: string): boolean =>
  safeEqual(hashLinkSecret(secret), storedHash);
