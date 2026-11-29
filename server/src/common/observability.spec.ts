import { JsonLogger, groupTag, requestContext, requestLogger, routeOf } from './observability';

describe('JsonLogger', () => {
  const lines: string[] = [];
  const logger = new JsonLogger((line) => lines.push(line), 'commandvibe-ks');

  beforeEach(() => (lines.length = 0));

  it('should write one Cloud Logging line with severity, context and the request it belongs to', () => {
    requestContext.run({ requestId: 'r1', trace: 'abc123' }, () => logger.warn('push not sent', 'PushNotifier'));
    expect(JSON.parse(lines[0])).toEqual({
      severity: 'WARNING',
      message: 'push not sent',
      context: 'PushNotifier',
      requestId: 'r1',
      'logging.googleapis.com/trace': 'projects/commandvibe-ks/traces/abc123',
    });
  });

  it('should write an Error object with its message and stack, not as an empty object', () => {
    logger.error(new Error('SESSION_SIGNING_KEY is required'), undefined, 'ExceptionHandler');
    const entry = JSON.parse(lines[0]);
    expect(entry.message).toBe('Error: SESSION_SIGNING_KEY is required');
    expect(entry.stack).toContain('observability.spec');
    expect(entry.context).toBe('ExceptionHandler');
  });

  it('should keep the stack of an error and carry structured fields', () => {
    logger.error('advance failed', 'Error: boom\n    at x', 'TickController');
    expect(JSON.parse(lines[0])).toMatchObject({
      severity: 'ERROR',
      stack: 'Error: boom\n    at x',
      context: 'TickController',
    });
    logger.event('INFO', 'tick', { durationMs: 1200, advanced: 3 });
    expect(JSON.parse(lines[1])).toEqual({
      severity: 'INFO',
      message: 'tick',
      event: 'tick',
      durationMs: 1200,
      advanced: 3,
    });
  });
});

describe('groupTag and routeOf', () => {
  it('should tag a group without its id, and log the route pattern rather than the raw path', () => {
    const tag = groupTag('abcdefabcdefabcdefab');
    expect(tag).toMatch(/^[a-f0-9]{12}$/);
    expect(tag).not.toContain('abcdef');
    expect(groupTag('abcdefabcdefabcdefab')).toBe(tag);
    expect(routeOf({ route: { path: '/groups/:id/days/:day/submission' }, path: '/groups/x/days/0/submission' })).toBe(
      '/groups/:id/days/:day/submission',
    );
    expect(routeOf({ path: '/p/some-signed-token' })).toBe('unmatched');
  });
});

describe('requestLogger', () => {
  it('should answer with a request id and log the route, status, duration and a tag of the group', () => {
    const lines: string[] = [];
    const middleware = requestLogger(new JsonLogger((line) => lines.push(line)));
    const headers: Record<string, string> = {};
    let finish = () => undefined as void;
    const request = {
      method: 'GET',
      headers: { 'x-cloud-trace-context': 'trace9/1;o=1' },
      route: { path: '/groups/:id/today' },
      params: { id: 'abcdefabcdefabcdefab' },
    };
    const response = {
      statusCode: 503,
      setHeader: (name: string, value: string) => (headers[name] = value),
      on: (_: 'finish', fn: () => void) => (finish = fn),
    };
    let seenInside: string | undefined;
    middleware(request, response, () => (seenInside = requestContext.getStore()?.requestId));
    finish();

    expect(headers['x-request-id']).toMatch(/^[a-f0-9]{16}$/);
    expect(seenInside).toBe(headers['x-request-id']);
    const entry = JSON.parse(lines[0]);
    expect(entry).toMatchObject({
      severity: 'ERROR',
      event: 'request',
      method: 'GET',
      route: '/groups/:id/today',
      status: 503,
      group: groupTag('abcdefabcdefabcdefab'),
      requestId: headers['x-request-id'],
      'logging.googleapis.com/trace': 'projects/commandvibe-ks/traces/trace9',
    });
    expect(typeof entry.durationMs).toBe('number');
    expect(lines[0]).not.toContain('abcdefabcdefabcdefab');
  });
});
