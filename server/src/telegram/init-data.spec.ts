import { createHmac } from 'node:crypto';
import { verifyInitData } from './init-data';

const botToken = '123456:test-token';
const now = new Date('2026-12-03T10:00:00Z');
const seconds = (d: Date) => Math.floor(d.getTime() / 1000);

/** Builds initData the way Telegram signs it. */
function signed(fields: Record<string, string>, token = botToken): string {
  const check = Object.entries(fields)
    .sort(([a], [b]) => (a < b ? -1 : 1))
    .map(([k, v]) => `${k}=${v}`)
    .join('\n');
  const secret = createHmac('sha256', 'WebAppData').update(token).digest();
  const hash = createHmac('sha256', secret).update(check).digest('hex');
  return new URLSearchParams({ ...fields, hash }).toString();
}

const fresh = (overrides: Record<string, string> = {}) => ({
  auth_date: String(seconds(now) - 60),
  query_id: 'AAH',
  user: JSON.stringify({ id: 4242, first_name: 'Ira' }),
  ...overrides,
});

describe('verifyInitData', () => {
  it('should accept data signed with the bot token and return the user id', () => {
    expect(verifyInitData(signed(fresh()), botToken, now)).toEqual({ id: '4242' });
  });

  it('should refuse data signed with another token', () => {
    expect(verifyInitData(signed(fresh(), '999:other'), botToken, now)).toBeUndefined();
  });

  it('should refuse data that was changed after signing', () => {
    const tampered = signed(fresh()).replace('4242', '4243');
    const swapped = signed(fresh({ user: JSON.stringify({ id: 1 }) })).replace('hash=', 'hash=0');
    expect(verifyInitData(tampered, botToken, now)).toBeUndefined();
    expect(verifyInitData(swapped, botToken, now)).toBeUndefined();
  });

  it('should refuse data without a hash, an empty string and garbage', () => {
    expect(verifyInitData('auth_date=1&user=%7B%7D', botToken, now)).toBeUndefined();
    expect(verifyInitData('', botToken, now)).toBeUndefined();
    expect(verifyInitData('%%%', botToken, now)).toBeUndefined();
  });

  it('should refuse data older than a day, and data from the future', () => {
    const old = fresh({ auth_date: String(seconds(now) - 24 * 3600 - 1) });
    const future = fresh({ auth_date: String(seconds(now) + 600) });
    expect(verifyInitData(signed(old), botToken, now)).toBeUndefined();
    expect(verifyInitData(signed(future), botToken, now)).toBeUndefined();
  });

  it('should refuse a signed payload whose user is missing or has no numeric id', () => {
    const withoutUser: Record<string, string> = fresh();
    delete withoutUser.user;
    expect(verifyInitData(signed(withoutUser), botToken, now)).toBeUndefined();
    expect(verifyInitData(signed(fresh({ user: '{"id":"x"}' })), botToken, now)).toBeUndefined();
    expect(verifyInitData(signed(fresh({ user: 'not json' })), botToken, now)).toBeUndefined();
  });
});
