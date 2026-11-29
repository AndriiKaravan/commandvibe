import { createCipheriv, createDecipheriv, createHmac, hkdfSync } from 'node:crypto';
import { SubjectKind } from '../data/models';

export interface PhotoUrlClaims {
  /** Group. */
  g: string;
  /** Day index. */
  d: number;
  /** Author member id. */
  a: string;
  /** Submission version. */
  v: string;
  /** Which file. */
  x: 'photo' | 'blur';
  /** Kind of the viewer; `room` is the meeting room's big screen, which sees what any player sees. */
  k: SubjectKind | 'room';
  /** Viewer id. */
  s: string;
}

const windowSeconds = 300;
const ivBytes = 12;
const tagBytes = 16;
const graceSeconds = 600;

/** A separate key per purpose, so no new secret is needed and a session key never signs photo links. */
export function derivePhotoUrlKey(sessionSigningKey: Buffer): Buffer {
  return Buffer.from(hkdfSync('sha256', sessionSigningKey, '', 'commandvibe/photo-url/v1', 32));
}

const encode = (value: Buffer | string): string => Buffer.from(value).toString('base64url');

/**
 * Short-lived links to photo files. The expiry is quantised to five-minute windows, so the same link is handed out
 * within a window and browsers can cache it. The link only proves the server once agreed; it is checked again on use.
 * The claims are sealed with AES-GCM, so a link read off a screen or a network log names nobody.
 */
export class PhotoUrlSigner {
  private readonly sealKey: Buffer;
  private readonly ivKey: Buffer;

  constructor(key: Buffer) {
    this.sealKey = Buffer.from(hkdfSync('sha256', key, '', 'seal', 32));
    this.ivKey = Buffer.from(hkdfSync('sha256', key, '', 'iv', 32));
  }

  expiresAt(now: Date): Date {
    const seconds = Math.floor(now.getTime() / 1000 / windowSeconds) * windowSeconds + graceSeconds;
    return new Date(seconds * 1000);
  }

  sign(claims: PhotoUrlClaims, now: Date): string {
    const plain = Buffer.from(JSON.stringify({ ...claims, e: this.expiresAt(now).getTime() / 1000 }));
    // The nonce comes from the content, so one window gives one link (cacheable); equal links only mean equal claims.
    const iv = createHmac('sha256', this.ivKey).update(plain).digest().subarray(0, ivBytes);
    const cipher = createCipheriv('aes-256-gcm', this.sealKey, iv);
    const sealed = Buffer.concat([cipher.update(plain), cipher.final()]);
    return `/p/${encode(Buffer.concat([iv, sealed, cipher.getAuthTag()]))}`;
  }

  verify(token: string, now: Date): PhotoUrlClaims | undefined {
    return this.verifyWithExpiry(token, now)?.claims;
  }

  /** Like [verify], also telling when the link stops working (for cache headers). */
  verifyWithExpiry(token: string, now: Date): { claims: PhotoUrlClaims; expiresAt: Date } | undefined {
    try {
      const bytes = Buffer.from(token, 'base64url');
      if (bytes.length <= ivBytes + tagBytes || encode(bytes) !== token) {
        return undefined;
      }
      const decipher = createDecipheriv('aes-256-gcm', this.sealKey, bytes.subarray(0, ivBytes));
      decipher.setAuthTag(bytes.subarray(bytes.length - tagBytes));
      const plain = Buffer.concat([decipher.update(bytes.subarray(ivBytes, bytes.length - tagBytes)), decipher.final()]);
      const parsed = JSON.parse(plain.toString('utf8')) as PhotoUrlClaims & { e: number };
      if (typeof parsed.e !== 'number' || parsed.e * 1000 <= now.getTime()) {
        return undefined;
      }
      return {
        claims: { g: parsed.g, d: parsed.d, a: parsed.a, v: parsed.v, x: parsed.x, k: parsed.k, s: parsed.s },
        expiresAt: new Date(parsed.e * 1000),
      };
    } catch {
      return undefined;
    }
  }
}
