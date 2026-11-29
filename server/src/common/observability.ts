import { LoggerService } from '@nestjs/common';
import { AsyncLocalStorage } from 'node:async_hooks';
import { createHash, randomBytes } from 'node:crypto';

/** The request a log line belongs to; set once per HTTP request. */
export const requestContext = new AsyncLocalStorage<{ requestId: string; trace?: string }>();

type Severity = 'DEBUG' | 'INFO' | 'WARNING' | 'ERROR' | 'CRITICAL';

/** A group in logs without its id: enough to follow one group's trouble, nothing to look it up by. */
export function groupTag(groupId: string): string {
  return createHash('sha256').update(groupId).digest('hex').slice(0, 12);
}

/** The route pattern (`/groups/:id/...`): ids and signed tokens in the raw path never reach the logs. */
export function routeOf(request: { route?: { path?: string }; path?: string }): string {
  return request.route?.path ?? 'unmatched';
}

/**
 * One JSON line per entry, the shape Cloud Logging reads on Cloud Run: `severity`, `message`, the request
 * id and the trace that ties the lines of one request together. Callers pass ids and error names only.
 */
export class JsonLogger implements LoggerService {
  constructor(
    private readonly write: (line: string) => void = (line) => process.stdout.write(`${line}\n`),
    private readonly project = process.env.GOOGLE_CLOUD_PROJECT ?? 'commandvibe-ks',
  ) {}

  log(message: unknown, context?: string): void {
    this.entry('INFO', message, context);
  }

  warn(message: unknown, context?: string): void {
    this.entry('WARNING', message, context);
  }

  debug(message: unknown, context?: string): void {
    this.entry('DEBUG', message, context);
  }

  verbose(message: unknown, context?: string): void {
    this.entry('DEBUG', message, context);
  }

  fatal(message: unknown, context?: string): void {
    this.entry('CRITICAL', message, context);
  }

  error(message: unknown, stackOrContext?: string, context?: string): void {
    // Nest passes (message, stack, context), or (message, context) when there is no stack.
    const hasStack = context !== undefined || (stackOrContext?.includes('\n') ?? false);
    this.entry('ERROR', message, hasStack ? context : stackOrContext, hasStack ? { stack: stackOrContext } : {});
  }

  /** A named event with numbers to count or measure; log-based metrics filter on `event`. */
  event(
    severity: Severity,
    event: string,
    fields: Record<string, string | number | boolean> = {},
    request = requestContext.getStore(),
  ): void {
    this.write(JSON.stringify({ severity, message: event, event, ...fields, ...this.request(request) }));
  }

  private entry(severity: Severity, message: unknown, context?: string, extra: Record<string, unknown> = {}): void {
    // JSON.stringify of an Error is "{}", which would hide why the server failed.
    const stack = (extra.stack as string | undefined) ?? (message instanceof Error ? message.stack : undefined);
    this.write(
      JSON.stringify({
        severity,
        message:
          message instanceof Error
            ? `${message.name}: ${message.message}`
            : typeof message === 'string'
              ? message
              : JSON.stringify(message),
        ...(context ? { context } : {}),
        ...extra,
        ...(stack ? { stack } : {}),
        ...this.request(),
      }),
    );
  }

  private request(current = requestContext.getStore()): Record<string, string> {
    if (!current) {
      return {};
    }
    return {
      requestId: current.requestId,
      ...(current.trace ? { 'logging.googleapis.com/trace': `projects/${this.project}/traces/${current.trace}` } : {}),
    };
  }
}

type Request = {
  method: string;
  headers: Record<string, string | string[] | undefined>;
  route?: { path?: string };
  path?: string;
  params?: Record<string, string>;
};
type Response = {
  statusCode: number;
  setHeader(name: string, value: string): void;
  on(event: 'finish', fn: () => void): void;
};

/** Gives every request an id (returned as `x-request-id`) and logs one line when it ends, with its duration. */
export function requestLogger(logger: JsonLogger) {
  return (request: Request, response: Response, next: () => void): void => {
    const started = process.hrtime.bigint();
    const cloudTrace = request.headers['x-cloud-trace-context'];
    const trace = (Array.isArray(cloudTrace) ? cloudTrace[0] : cloudTrace)?.split('/')[0];
    const requestId = randomBytes(8).toString('hex');
    response.setHeader('x-request-id', requestId);
    const context = { requestId, ...(trace ? { trace } : {}) };
    requestContext.run(context, () => {
      // 'finish' fires outside this request's async context, so its ids are passed along by hand.
      response.on('finish', () => {
        const groupId = request.params?.id;
        logger.event(
          response.statusCode >= 500 ? 'ERROR' : 'INFO',
          'request',
          {
            method: request.method,
            route: routeOf(request),
            status: response.statusCode,
            durationMs: Number((process.hrtime.bigint() - started) / 1_000_000n),
            ...(groupId && /^[a-f0-9]{20}$/.test(groupId) ? { group: groupTag(groupId) } : {}),
          },
          context,
        );
      });
      next();
    });
  };
}

/** Writes the app's events in production; tests and local runs stay quiet unless `LOG_EVENTS` is set. */
const eventLogger = new JsonLogger();
export function logEvent(
  severity: Severity,
  event: string,
  fields: Record<string, string | number | boolean> = {},
): void {
  if (process.env.K_SERVICE || process.env.LOG_EVENTS) {
    eventLogger.event(severity, event, fields);
  }
}
