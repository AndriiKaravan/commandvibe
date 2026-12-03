import { createCipheriv, createDecipheriv, randomBytes } from 'node:crypto';

const algorithm = 'aes-256-gcm';

/** Keeps webhook links unreadable at rest: anyone with the link can post to the team's channel. */
export class UrlSealer {
  constructor(private readonly key: Buffer) {
    if (key.length !== 32) {
      throw new Error('WEBHOOK_URL_KEY must be 32 bytes');
    }
  }

  seal(url: string): string {
    const iv = randomBytes(12);
    const cipher = createCipheriv(algorithm, this.key, iv);
    const data = Buffer.concat([cipher.update(url, 'utf8'), cipher.final()]);
    return ['v1', iv, cipher.getAuthTag(), data]
      .map((part) => (typeof part === 'string' ? part : part.toString('base64url')))
      .join('.');
  }

  /** Throws when [sealed] was changed or sealed with another key. */
  open(sealed: string): string {
    const [version, iv, tag, data] = sealed.split('.');
    if (version !== 'v1' || !iv || !tag || data === undefined) {
      throw new Error('not a sealed link');
    }
    const decipher = createDecipheriv(algorithm, this.key, Buffer.from(iv, 'base64url'));
    decipher.setAuthTag(Buffer.from(tag, 'base64url'));
    return Buffer.concat([decipher.update(Buffer.from(data, 'base64url')), decipher.final()]).toString('utf8');
  }
}

// Local and test runs only; real storage needs the key from Secret Manager.
const localKey = Buffer.alloc(32, 7);

/** The sealer for this run; undefined turns the feature off. */
export function sealerFromEnv(storage: 'memory' | 'firestore'): UrlSealer | undefined {
  const key = process.env.WEBHOOK_URL_KEY;
  if (key) {
    return new UrlSealer(Buffer.from(key, 'base64'));
  }
  return storage === 'memory' ? new UrlSealer(localKey) : undefined;
}
