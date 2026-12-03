import { randomBytes } from 'node:crypto';
import { UrlSealer, sealerFromEnv } from './sealing';

const url = 'https://hooks.slack.com/services/T000/B000/abcdWXYZ';

describe('UrlSealer', () => {
  const sealer = new UrlSealer(randomBytes(32));

  it('should open what it sealed, and never keep the URL readable', () => {
    const sealed = sealer.seal(url);
    expect(sealed).not.toContain('hooks');
    expect(sealed.startsWith('v1.')).toBe(true);
    expect(sealer.open(sealed)).toBe(url);
  });

  it('should seal the same URL differently each time', () => {
    expect(sealer.seal(url)).not.toBe(sealer.seal(url));
  });

  it('should refuse a sealed text that was changed or sealed with another key', () => {
    const sealed = sealer.seal(url);
    const parts = sealed.split('.');
    const last = parts[3];
    parts[3] = (last[0] === 'A' ? 'B' : 'A') + last.slice(1);
    expect(() => sealer.open(parts.join('.'))).toThrow();
    expect(() => new UrlSealer(randomBytes(32)).open(sealed)).toThrow();
    expect(() => sealer.open('garbage')).toThrow();
  });

  it('should take only a 32-byte key', () => {
    expect(() => new UrlSealer(randomBytes(16))).toThrow();
  });
});

describe('sealerFromEnv', () => {
  const saved = process.env.WEBHOOK_URL_KEY;
  afterEach(() => {
    if (saved === undefined) {
      delete process.env.WEBHOOK_URL_KEY;
    } else {
      process.env.WEBHOOK_URL_KEY = saved;
    }
  });

  it('should be off on the real storage without a key, and on with one', () => {
    delete process.env.WEBHOOK_URL_KEY;
    expect(sealerFromEnv('firestore')).toBeUndefined();
    process.env.WEBHOOK_URL_KEY = randomBytes(32).toString('base64');
    expect(sealerFromEnv('firestore')?.open(sealerFromEnv('firestore')!.seal(url))).toBe(url);
  });

  it('should use a local key in memory runs', () => {
    delete process.env.WEBHOOK_URL_KEY;
    expect(sealerFromEnv('memory')).toBeInstanceOf(UrlSealer);
  });
});
