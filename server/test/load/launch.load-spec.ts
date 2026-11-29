import { INestApplication } from '@nestjs/common';
import request from 'supertest';
import { CELLS, GROUPS, MEMBERS, NOTIFICATIONS, SANTA, SUBMISSIONS } from '../../src/data/repositories';
import { FakeFirebase, createTestApp } from '../test-app';
import { TestSocket } from '../ws-client';

// Opt-in launch-size run: `npm run test:load` (LOAD_GROUPS, LOAD_MEMBERS, LOAD_DB_MS override the size and the store latency).
const groupCount = Number(process.env.LOAD_GROUPS ?? 200);
const membersPerGroup = Number(process.env.LOAD_MEMBERS ?? 20);
// Firestore answers in tens of milliseconds; the memory store in microseconds hides how many round trips a tick makes.
const storeLatencyMs = Number(process.env.LOAD_DB_MS ?? 20);
const kyivToday = new Intl.DateTimeFormat('en-CA', { timeZone: 'Europe/Kyiv' }).format(new Date());

async function inBatches<T, R>(items: T[], width: number, work: (item: T) => Promise<R>): Promise<R[]> {
  const results: R[] = [];
  for (let start = 0; start < items.length; start += width) {
    results.push(...(await Promise.all(items.slice(start, start + width).map(work))));
  }
  return results;
}

async function timed<T>(work: () => Promise<T>): Promise<{ ms: number; value: T }> {
  const started = performance.now();
  const value = await work();
  return { ms: Math.round(performance.now() - started), value };
}

function percentile(values: number[], share: number): number {
  const sorted = [...values].sort((a, b) => a - b);
  return Math.round(sorted[Math.min(sorted.length - 1, Math.floor(sorted.length * share))]);
}

/** Counts store round trips and makes each one cost [latencyMs], as a remote database would. */
function slowStore(app: INestApplication, latencyMs: number): { calls: () => number; reset: () => void } {
  let calls = 0;
  for (const token of [GROUPS, MEMBERS, CELLS, SUBMISSIONS, NOTIFICATIONS, SANTA]) {
    const repository = app.get(token) as Record<string, unknown>;
    let proto = Object.getPrototypeOf(repository) as object | null;
    const names = new Set<string>();
    while (proto && proto !== Object.prototype) {
      Object.getOwnPropertyNames(proto).forEach((name) => names.add(name));
      proto = Object.getPrototypeOf(proto) as object | null;
    }
    for (const name of names) {
      const original = repository[name];
      if (name === 'constructor' || typeof original !== 'function') {
        continue;
      }
      repository[name] = async (...args: unknown[]) => {
        calls++;
        await new Promise((resolve) => setTimeout(resolve, latencyMs));
        return (original as (...a: unknown[]) => unknown).apply(repository, args);
      };
    }
  }
  return { calls: () => calls, reset: () => (calls = 0) };
}

describe('Launch load', () => {
  let app: INestApplication;
  const firebase = new FakeFirebase();
  const clock = { now: new Date() };
  const sockets: TestSocket[] = [];
  const report: Record<string, string | number> = {};

  beforeAll(async () => {
    app = await createTestApp({
      firebase,
      clock,
      tick: {
        config: { audience: 'load', invoker: 'tick@load.test' },
        verifier: { verify: async () => ({ email: 'tick@load.test', emailVerified: true }) },
      },
    });
  });

  afterAll(async () => {
    sockets.forEach((socket) => socket.close());
    await app.close();
    console.log(
      `Launch load (${groupCount} groups × ${membersPerGroup}, store ${storeLatencyMs} ms):\n${Object.entries(report)
        .map(([key, value]) => `  ${key}: ${value}`)
        .join('\n')}`,
    );
  });

  const api = () => request(app.getHttpServer());

  it('should open the day for every group within the minute and tell every member', async () => {
    const groups = await inBatches([...Array(groupCount).keys()], 20, async (index) => {
      const uid = `load-${index}`;
      firebase.users.set(uid, { uid, email: `${uid}@example.com`, name: 'Owner', provider: 'google.com' });
      const owner = `Bearer ${(await api().post('/auth/organizer').send({ idToken: uid })).body.accessToken}`;
      const created = await api()
        .post('/groups')
        .set('authorization', owner)
        .send({ name: `Group ${index}`, timezone: 'Europe/Kyiv', playsToo: false });
      const groupId = created.body.group.id as string;
      await api()
        .put(`/groups/${groupId}/game`)
        .set('authorization', owner)
        .send({ startDate: kyivToday, days: 7, openTime: '00:00', mode: 'auto', categories: ['home'] })
        .expect(200);
      return { groupId, token: (created.body.inviteUrl as string).split('/j/')[1] };
    });

    const joinTimes: number[] = [];
    const members = await inBatches(
      groups.flatMap((group) => [...Array(membersPerGroup).keys()].map((index) => ({ ...group, index }))),
      50,
      async ({ groupId, token, index }) => {
        const { ms, value } = await timed(() =>
          api()
            .post('/join')
            .send({ consent: { version: 'test' }, token, displayName: `Player ${index}` }),
        );
        joinTimes.push(ms);
        expect(value.status).toBe(201);
        return { groupId, auth: `Bearer ${value.body.accessToken}`, accessToken: value.body.accessToken as string };
      },
    );
    report['join p50/p95, ms'] = `${percentile(joinTimes, 0.5)} / ${percentile(joinTimes, 0.95)}`;

    const connect = await timed(() =>
      inBatches(members, 100, async (member) => {
        const socket = await TestSocket.connect(app, member.accessToken);
        sockets.push(socket);
        await socket.next((frame) => frame.t === 'ready', 15000);
        const id = socket.subscribe(`group:${member.groupId}`);
        await socket.next((frame) => frame.t === 'ack' && frame.id === id, 15000);
        return socket;
      }),
    );
    report['sockets connected and subscribed'] = `${sockets.length} in ${connect.ms} ms`;

    const store = slowStore(app, storeLatencyMs);
    const tick = () => api().post('/internal/tick').set('authorization', 'Bearer load').expect(201);

    const opening = await timed(tick);
    report['tick that opens the day, ms'] = opening.ms;
    report['tick that opens the day, store calls'] = store.calls();
    expect(opening.value.body).toEqual({ advanced: groupCount, failed: 0 });

    const delivered = await timed(async () => {
      const deadline = Date.now() + 15000;
      let count = 0;
      while (Date.now() < deadline) {
        count = sockets.filter((socket) => socket.frames.some((frame) => frame.type === 'day.opened')).length;
        if (count === sockets.length) {
          break;
        }
        await new Promise((resolve) => setTimeout(resolve, 50));
      }
      return count;
    });
    report['members told the day opened'] = `${delivered.value} / ${sockets.length}`;
    expect(delivered.value).toBe(sockets.length);

    store.reset();
    clock.now = new Date(clock.now.getTime() + 60_000);
    const idle = await timed(tick);
    report['next minute tick, ms'] = idle.ms;
    report['next minute tick, store calls'] = store.calls();

    const todayTimes: number[] = [];
    const surge = await timed(() =>
      inBatches(members, 50, async (member) => {
        const { ms, value } = await timed(() =>
          api().get(`/groups/${member.groupId}/today`).set('authorization', member.auth),
        );
        todayTimes.push(ms);
        return value.status;
      }),
    );
    report['morning surge: every member opens Today'] =
      `${surge.ms} ms in all, p50/p95 ${percentile(todayTimes, 0.5)} / ${percentile(todayTimes, 0.95)} ms`;
    expect(surge.value.every((status) => status === 200)).toBe(true);

    store.reset();
    // Last, as it moves the clock past the members' access tokens. Kyiv winter time: the evening when everyone who has not sent a photo gets a reminder.
    clock.now = new Date(`${kyivToday}T20:00:00+02:00`);
    const evening = await timed(tick);
    report['evening tick with reminders, ms'] = evening.ms;
    report['evening tick with reminders, store calls'] = store.calls();

    expect(opening.ms).toBeLessThan(60_000);
    expect(idle.ms).toBeLessThan(60_000);
    expect(evening.ms).toBeLessThan(60_000);
  });
});
