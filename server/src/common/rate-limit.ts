import {
  CanActivate,
  ExecutionContext,
  HttpException,
  HttpStatus,
  Inject,
  Injectable,
  Optional,
  SetMetadata,
} from '@nestjs/common';
import { Reflector } from '@nestjs/core';

export interface RatePolicy {
  limit: number;
  windowMs: number;
}

const minute = 60_000;

/**
 * Named limits for the routes a stranger or a script could hammer: sign-in, joining, uploads, writing
 * to others, the final video. Counted per instance in memory; Cloud Run's few instances only
 * multiply a limit by their number, which still stops a script.
 */
export const ratePolicies = {
  signIn: { limit: 20, windowMs: minute },
  join: { limit: 20, windowMs: minute },
  upload: { limit: 12, windowMs: minute },
  write: { limit: 30, windowMs: minute },
  complaint: { limit: 10, windowMs: minute },
  link: { limit: 10, windowMs: minute },
  video: { limit: 3, windowMs: 10 * minute },
} satisfies Record<string, RatePolicy>;

export type RatePolicyName = keyof typeof ratePolicies;

const RATE_LIMIT = 'rateLimit';

/** Limits the route by [policy]: per session when signed in, per client address otherwise. */
export const RateLimit = (policy: RatePolicyName): MethodDecorator => SetMetadata(RATE_LIMIT, policy);

/** Lets tests that join dozens of players from one address switch the limits off. */
export const RATE_LIMITS_ON = Symbol('RATE_LIMITS_ON');

export class RateLimiter {
  private readonly windows = new Map<string, { startedAt: number; count: number; windowMs: number }>();

  constructor(private readonly now: () => number = Date.now) {}

  get size(): number {
    return this.windows.size;
  }

  take(key: string, policy: RatePolicy): { allowed: true } | { allowed: false; retryAfterSeconds: number } {
    const now = this.now();
    this.sweep(now);
    const window = this.windows.get(key);
    if (!window || now - window.startedAt >= policy.windowMs) {
      this.windows.set(key, { startedAt: now, count: 1, windowMs: policy.windowMs });
      return { allowed: true };
    }
    if (window.count >= policy.limit) {
      return { allowed: false, retryAfterSeconds: Math.ceil((window.startedAt + policy.windowMs - now) / 1000) };
    }
    window.count++;
    return { allowed: true };
  }

  private lastSweep = 0;

  private sweep(now: number): void {
    if (now - this.lastSweep < 1000) {
      return;
    }
    this.lastSweep = now;
    for (const [key, window] of this.windows) {
      if (now - window.startedAt >= window.windowMs) {
        this.windows.delete(key);
      }
    }
  }
}

type RequestLike = { headers: Record<string, string | string[] | undefined>; socket: { remoteAddress?: string } };

/** Cloud Run's front end appends the real address last; anything before it the client may have written. */
export function clientIp(request: RequestLike): string {
  const header = request.headers['x-forwarded-for'];
  const forwarded = (Array.isArray(header) ? header.join(',') : (header ?? ''))
    .split(',')
    .map((part) => part.trim())
    .filter(Boolean);
  return forwarded[forwarded.length - 1] ?? request.socket.remoteAddress ?? 'unknown';
}

@Injectable()
export class RateLimitGuard implements CanActivate {
  private readonly limiter = new RateLimiter();

  constructor(
    private readonly reflector: Reflector,
    @Optional() @Inject(RATE_LIMITS_ON) private readonly on: boolean = true,
  ) {}

  canActivate(context: ExecutionContext): boolean {
    const name = this.reflector.get<RatePolicyName | undefined>(RATE_LIMIT, context.getHandler());
    if (!name || this.on === false) {
      return true;
    }
    const request = context.switchToHttp().getRequest<RequestLike & { auth?: { subject?: { id: string } } }>();
    const who = request.auth?.subject?.id ?? clientIp(request);
    const result = this.limiter.take(`${name}:${who}`, ratePolicies[name]);
    if (!result.allowed) {
      context
        .switchToHttp()
        .getResponse<{ setHeader(name: string, value: string): void }>()
        .setHeader('Retry-After', String(result.retryAfterSeconds));
      throw new HttpException({ statusCode: 429, message: 'rate_limited' }, HttpStatus.TOO_MANY_REQUESTS);
    }
    return true;
  }
}
