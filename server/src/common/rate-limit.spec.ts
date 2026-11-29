import { RateLimiter, clientIp } from './rate-limit';

describe('RateLimiter', () => {
  it('should allow the limit within the window, refuse the next one and say when to come back', () => {
    let now = 0;
    const limiter = new RateLimiter(() => now);
    const policy = { limit: 3, windowMs: 60_000 };
    for (let call = 0; call < 3; call++) {
      expect(limiter.take('join:1.2.3.4', policy)).toEqual({ allowed: true });
    }
    expect(limiter.take('join:1.2.3.4', policy)).toEqual({ allowed: false, retryAfterSeconds: 60 });
    expect(limiter.take('join:5.6.7.8', policy)).toEqual({ allowed: true });

    now = 30_000;
    expect(limiter.take('join:1.2.3.4', policy)).toEqual({ allowed: false, retryAfterSeconds: 30 });
    now = 60_000;
    expect(limiter.take('join:1.2.3.4', policy)).toEqual({ allowed: true });
  });

  it('should forget keys whose window is over, so memory does not grow with every visitor', () => {
    let now = 0;
    const limiter = new RateLimiter(() => now);
    for (let index = 0; index < 1000; index++) {
      limiter.take(`k${index}`, { limit: 1, windowMs: 1000 });
    }
    now = 5000;
    limiter.take('fresh', { limit: 1, windowMs: 1000 });
    expect(limiter.size).toBe(1);
  });
});

describe('clientIp', () => {
  it('should take the address the proxy added last, not one the client wrote itself', () => {
    expect(clientIp({ headers: { 'x-forwarded-for': '6.6.6.6, 9.8.7.6' }, socket: {} })).toBe('9.8.7.6');
    expect(clientIp({ headers: {}, socket: { remoteAddress: '127.0.0.1' } })).toBe('127.0.0.1');
  });
});
