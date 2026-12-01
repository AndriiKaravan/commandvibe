import { INestApplication, RequestMethod } from '@nestjs/common';
import { METHOD_METADATA, PATH_METADATA } from '@nestjs/common/constants';
import { ModulesContainer } from '@nestjs/core';
import { IS_PUBLIC_KEY } from '../src/shared/app_check';
import { jpeg } from '../src/photos/testing/fixture-images';
import { gameFixture } from './game-fixture';
import { FakeFirebase, createTestApp } from './test-app';

interface Route {
  method: string;
  path: string;
}

const meta = <T>(key: string, target: object): T | undefined => Reflect.getMetadata(key, target) as T | undefined;

/** Every non-public route of every controller, from Nest's own metadata, so a new endpoint is never missed. */
function routesOf(app: INestApplication): Route[] {
  const routes: Route[] = [];
  for (const module of app.get(ModulesContainer).values()) {
    for (const wrapper of module.controllers.values()) {
      const type = wrapper.metatype as (new (...args: never[]) => object) | undefined;
      if (!type) {
        continue;
      }
      const base = meta<string>(PATH_METADATA, type) ?? '';
      const classPublic = meta<boolean>(IS_PUBLIC_KEY, type) === true;
      const proto = type.prototype as Record<string, unknown>;
      for (const name of Object.getOwnPropertyNames(proto)) {
        const handler = proto[name];
        if (name === 'constructor' || typeof handler !== 'function') {
          continue;
        }
        const path = meta<string | string[]>(PATH_METADATA, handler);
        const method = meta<RequestMethod>(METHOD_METADATA, handler);
        if (path === undefined || method === undefined || classPublic || meta<boolean>(IS_PUBLIC_KEY, handler)) {
          continue;
        }
        for (const one of Array.isArray(path) ? path : [path]) {
          const full = `/${[base, one].filter((part) => part && part !== '/').join('/')}`.replace(/\/+/g, '/');
          routes.push({ method: RequestMethod[method].toLowerCase(), path: full });
        }
      }
    }
  }
  return routes;
}

/** A body each route would accept, so the request reaches the access check instead of stopping at validation. */
const validBodies: Record<string, object> = {
  'post /groups/:id/days/:day/submissions/:memberId/comments': { text: 'hi' },
  'patch /groups/:id/days/:day/submissions/:memberId/comments/:commentId': { text: 'hi' },
  'post /groups/:id/me/jokers': { kind: 'double' },
  'post /groups/:id/vote': { option: 0 },
  'put /groups/:id/days/:day/submission/final': { hidden: true },
  'put /groups/:id/days/:day/submissions/:memberId/hidden': { hidden: true },
  'put /groups/:id/me/avatar': { avatar: 'av01' },
  'put /groups/:id/me/notification-settings': { tasks: false },
  'patch /groups/:id/settings': { likesCountOnly: true },
  'post /groups/:id/personal-links': { names: ['Taras'] },
};
const imageRoutes = new Set(['put /groups/:id/me/avatar-photo']);

describe('Access matrix', () => {
  let app: INestApplication;
  const firebase = new FakeFirebase();
  let fixture: ReturnType<typeof gameFixture>;

  beforeAll(async () => {
    app = await createTestApp({ firebase });
    fixture = gameFixture(app, firebase);
  });

  afterAll(async () => {
    await app.close();
  });

  it("should refuse every group route of group B to group A's member and organizer", async () => {
    const a = await fixture.startedGame({ playsToo: true });
    const memberA = await fixture.join(a.token, 'Anna');
    const b = await fixture.startedGame();
    const memberB = await fixture.join(b.token, 'Bohdan');
    expect((await fixture.submit(b.groupId, memberB)).status).toBe(201);
    const photo = await jpeg({ width: 400, height: 400 });

    const groupRoutes = routesOf(app).filter((route) => route.path.includes(':id'));
    expect(groupRoutes.length).toBeGreaterThan(50);
    const fill = (path: string) =>
      path
        .replace(':id', b.groupId)
        .replace(':day', '0')
        .replace(':memberId', memberB.memberId)
        .replace(/:[a-zA-Z]+/g, 'abcdefabcdefabcdefab');

    const leaks: string[] = [];
    for (const route of groupRoutes) {
      for (const [who, auth] of [
        ['member of A', memberA.auth],
        ['organizer of A', a.owner],
      ] as const) {
        const key = `${route.method} ${route.path}`;
        const request = fixture.api()[route.method as 'get'](fill(route.path)).set('authorization', auth);
        const response = imageRoutes.has(key)
          ? await request.set('content-type', 'image/jpeg').send(photo)
          : await request.send(validBodies[key] ?? {});
        if (![401, 403, 404].includes(response.status)) {
          leaks.push(`${route.method.toUpperCase()} ${route.path} as ${who} → ${response.status}`);
        }
      }
    }
    expect(leaks).toEqual([]);
  }, 120_000);

  it("should refuse the organizer's routes to a member of the same group", async () => {
    const game = await fixture.startedGame();
    const member = await fixture.join(game.token, 'Ira');
    const other = await fixture.join(game.token, 'Taras');
    expect((await fixture.submit(game.groupId, other)).status).toBe(201);
    const photo = await jpeg({ width: 400, height: 400 });
    // Every route whose controller asks for the organizer (organizerUid), listed here on purpose.
    const organizerRoutes = [
      'delete /groups/:id/deletion',
      'delete /groups/:id/santa',
      'delete /groups/:id/screen',
      'delete /groups/:id/telegram',
      'delete /me/account',
      'get /catalog',
      'get /groups',
      'get /groups/:id/complaints',
      'get /groups/:id/invite',
      'get /groups/:id/final/video.mp4',
      'get /groups/:id/personal-links',
      'get /groups/:id/report',
      'get /groups/:id/report.csv',
      'patch /groups/:id/members/:memberId/name',
      'patch /groups/:id/settings',
      'post /groups',
      'post /groups/:id/calendar/days/:day/move',
      'post /groups/:id/calendar/days/:day/other',
      'post /groups/:id/days/:day/submissions/:memberId/complaints/dismiss',
      'post /groups/:id/deletion',
      'post /groups/:id/final/video',
      'post /groups/:id/invite/close',
      'post /groups/:id/invite/rotate',
      'post /groups/:id/members/:memberId/approve',
      'post /groups/:id/members/:memberId/avatar/reset',
      'post /groups/:id/members/:memberId/remove',
      'post /groups/:id/members/:memberId/reset-pin',
      'post /groups/:id/personal-links',
      'post /groups/:id/roulette/pick-member',
      'post /groups/:id/santa/draw',
      'post /groups/:id/screen',
      'post /groups/:id/telegram/link-code',
      'post /groups/:id/vote/close',
      'put /groups/:id/calendar/days/:day/task',
      'put /groups/:id/days/:day/submissions/:memberId/hidden',
      'put /groups/:id/game',
      'put /groups/:id/prizes',
      'put /groups/:id/santa',
    ];
    const bodies: Record<string, object> = {
      ...validBodies,
      'patch /groups/:id/members/:memberId/name': { displayName: 'Новe' },
      'post /groups/:id/calendar/days/:day/move': { to: 3 },
      'put /groups/:id/calendar/days/:day/task': { custom: { title: { uk: 'Х' }, description: { uk: 'Х' } } },
      'post /groups': { name: 'Mine', timezone: 'Europe/Kyiv', playsToo: false },
      'put /groups/:id/prizes': { places: ['Кава'], showNow: true },
      'put /groups/:id/santa': { drawAt: '2030-01-01T00:00:00.000Z' },
      'put /groups/:id/game': { startDate: '2030-01-01', days: 7, mode: 'auto', categories: ['home'] },
    };
    const leaks: string[] = [];
    for (const key of organizerRoutes) {
      const [method, path] = key.split(' ');
      const url = path.replace(':id', game.groupId).replace(':day', '3').replace(':memberId', other.memberId);
      const request = fixture.api()[method as 'get'](url).set('authorization', member.auth);
      const response = imageRoutes.has(key)
        ? await request.set('content-type', 'image/jpeg').send(photo)
        : await request.send(bodies[key] ?? {});
      if (![401, 403, 404].includes(response.status)) {
        leaks.push(`${key} → ${response.status}`);
      }
    }
    expect(leaks).toEqual([]);
  }, 120_000);
});
