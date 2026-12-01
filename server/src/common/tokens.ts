import { createHash, createHmac, randomBytes, timingSafeEqual } from 'node:crypto';

/** A new 128-bit random token, URL-safe (design 6: invite and group link tokens). */
export function newToken(bytes = 16): string {
  return randomBytes(bytes).toString('base64url');
}

/** SHA-256 hex; only this is ever stored. */
export function hashToken(token: string): string {
  return createHash('sha256').update(token).digest('hex');
}

export function safeEqual(a: string, b: string): boolean {
  const left = Buffer.from(a);
  const right = Buffer.from(b);
  return left.length === right.length && timingSafeEqual(left, right);
}

/**
 * The invite token of a group at one reset count: the same inputs always give the same 128-bit token, so a printed
 * code lives until the organizer resets the link, yet the token cannot be guessed without the server key.
 */
export function inviteTokenFor(key: string, groupId: string, epoch: number): string {
  return createHmac('sha256', key)
    .update(`invite:v1:${groupId}:${epoch}`)
    .digest()
    .subarray(0, 16)
    .toString('base64url');
}
