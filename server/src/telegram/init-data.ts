import { createHmac } from 'node:crypto';
import { safeEqual } from '../common/tokens';

export interface TelegramUser {
  /** Telegram user id as a string; ids exceed 32 bits. */
  id: string;
}

const maxAgeSeconds = 24 * 60 * 60;
const futureToleranceSeconds = 5 * 60;

/**
 * Checks the `initData` a Telegram Mini App hands over (signed with the bot token, see
 * core.telegram.org/bots/webapps#validating-data-received-via-the-mini-app) and returns the user.
 * Undefined for anything that is not signed by this bot, is stale, or has no usable user.
 */
export function verifyInitData(initData: string, botToken: string, now: Date): TelegramUser | undefined {
  if (!initData || !botToken) {
    return undefined;
  }
  const params = new URLSearchParams(initData);
  const hash = params.get('hash');
  if (!hash) {
    return undefined;
  }
  params.delete('hash');
  const check = [...params.entries()]
    .sort(([a], [b]) => (a < b ? -1 : a > b ? 1 : 0))
    .map(([key, value]) => `${key}=${value}`)
    .join('\n');
  const secret = createHmac('sha256', 'WebAppData').update(botToken).digest();
  const expected = createHmac('sha256', secret).update(check).digest('hex');
  if (!safeEqual(expected, hash)) {
    return undefined;
  }
  const authDate = Number(params.get('auth_date'));
  const age = Math.floor(now.getTime() / 1000) - authDate;
  if (!Number.isFinite(authDate) || age > maxAgeSeconds || age < -futureToleranceSeconds) {
    return undefined;
  }
  try {
    const user = JSON.parse(params.get('user') ?? '') as { id?: unknown };
    return typeof user.id === 'number' && Number.isSafeInteger(user.id) ? { id: String(user.id) } : undefined;
  } catch {
    return undefined;
  }
}
