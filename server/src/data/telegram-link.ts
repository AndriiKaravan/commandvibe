import { safeEqual } from '../common/tokens';
import { Group } from './models';

/** Whether a pending chat link code with [secretHash] can still be spent at [now]. */
export function linkUsable(link: Group['telegramLink'], secretHash: string, now: Date): boolean {
  return link !== undefined && link.expiresAt.getTime() >= now.getTime() && safeEqual(link.secretHash, secretHash);
}
