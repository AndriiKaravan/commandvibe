import { INestApplication } from '@nestjs/common';
import { gameFixture } from './game-fixture';
import { FakeFirebase, createTestApp } from './test-app';

type Method = 'post' | 'put' | 'patch';

/** Bodies a broken or hostile client may send for a field. */
const junkFor = (field: string): Record<string, unknown>[] => [
  {},
  { [field]: '' },
  { [field]: '   ' },
  { [field]: 42 },
  { [field]: ['x'] },
  { [field]: { nested: true } },
  { [field]: 'x'.repeat(5000) },
];

describe('Request bodies', () => {
  let app: INestApplication;
  const firebase = new FakeFirebase();
  let fixture: ReturnType<typeof gameFixture>;
  let owner: string;
  let groupId: string;
  let draftId: string;
  let token: string;
  let member: { auth: string; memberId: string };

  beforeAll(async () => {
    app = await createTestApp({ firebase });
    fixture = gameFixture(app, firebase);
    ({ owner, groupId, token } = await fixture.startedGame());
    member = await fixture.join(token, 'Ira');
    expect((await fixture.submit(groupId, member)).status).toBe(201);
    const draft = await fixture
      .api()
      .post('/groups')
      .set('authorization', owner)
      .send({ name: 'Draft', timezone: 'Europe/Kyiv' })
      .expect(201);
    draftId = draft.body.group.id;
  });

  afterAll(async () => {
    await app.close();
  });

  const cases = (): [string, Method, string, () => string | undefined, Record<string, unknown>[]][] => [
    ['organizer sign-in', 'post', '/auth/organizer', () => undefined, junkFor('idToken')],
    ['refresh', 'post', '/auth/refresh', () => undefined, junkFor('refreshToken')],
    ['telegram sign-in', 'post', '/auth/telegram', () => undefined, junkFor('initData').map((b) => ({ token, ...b }))],
    [
      'join name',
      'post',
      '/join',
      () => undefined,
      junkFor('displayName').map((b) => ({ token, consent: { version: 'v1' }, ...b })),
    ],
    [
      'join token',
      'post',
      '/join',
      () => undefined,
      junkFor('token').map((b) => ({ displayName: 'Ola', consent: { version: 'v1' }, ...b })),
    ],
    [
      'returning name',
      'post',
      '/join/returning',
      () => undefined,
      junkFor('displayName').map((b) => ({ token, pin: '1234', ...b })),
    ],
    [
      'returning pin',
      'post',
      '/join/returning',
      () => undefined,
      junkFor('pin').map((b) => ({ token, displayName: 'Ira', ...b })),
    ],
    ['pin', 'put', '/me/pin', () => member.auth, junkFor('pin')],
    ['avatar', 'put', `/groups/{g}/me/avatar`, () => member.auth, junkFor('avatar')],
    ['rename', 'patch', `/groups/{g}/members/{m}/name`, () => owner, junkFor('displayName')],
    [
      'create group name',
      'post',
      '/groups',
      () => owner,
      junkFor('name').map((b) => ({ timezone: 'Europe/Kyiv', ...b })),
    ],
    ['create group zone', 'post', '/groups', () => owner, junkFor('timezone').map((b) => ({ name: 'Ok', ...b }))],
    ['settings', 'patch', `/groups/{g}/settings`, () => owner, junkFor('likesCountOnly')],
    [
      'game',
      'put',
      `/groups/{d}/game`,
      () => owner,
      junkFor('startDate').map((b) => ({ days: 7, mode: 'auto', categories: ['home'], ...b })),
    ],
    [
      'custom task',
      'put',
      `/groups/{g}/calendar/days/6/task`,
      () => owner,
      junkFor('custom').concat(junkFor('uk').map((b) => ({ custom: { title: b, description: { uk: 'Опис' } } }))),
    ],
    ['move', 'post', `/groups/{g}/calendar/days/6/move`, () => owner, junkFor('to')],
    ['comment', 'post', `/groups/{g}/days/0/submissions/{m}/comments`, () => member.auth, junkFor('text')],
    ['complaint', 'post', `/groups/{g}/days/0/submissions/{m}/complaints`, () => owner, junkFor('reason')],
    ['hide', 'put', `/groups/{g}/days/0/submissions/{m}/hidden`, () => owner, junkFor('hidden')],
    [
      'read',
      'post',
      `/groups/{g}/notifications/read`,
      () => member.auth,
      [
        { ids: '' },
        { ids: 42 },
        { ids: { nested: true } },
        { ids: [42] },
        { ids: Array.from({ length: 300 }, (_, k) => `n${k}`) },
      ],
    ],
    ['notification settings', 'put', `/groups/{g}/me/notification-settings`, () => member.auth, junkFor('tasks')],
  ];

  it.each([0])('should refuse every junk body with a 4xx and a code, never 2xx or 500', async () => {
    const accepted: string[] = [];
    for (const [name, method, rawPath, auth, bodies] of cases()) {
      const path = rawPath.replace('{g}', groupId).replace('{d}', draftId).replace('{m}', member.memberId);
      for (const body of bodies) {
        let call = fixture.api()[method](path).send(body);
        const header = auth();
        if (header) {
          call = call.set('authorization', header);
        }
        const response = await call;
        const errorBody = response.body as { code?: unknown; message?: unknown };
        const code = errorBody.code ?? errorBody.message;
        const fine = response.status >= 400 && response.status < 500 && typeof code === 'string';
        if (!fine) {
          accepted.push(`${name} ${JSON.stringify(body).slice(0, 60)} → ${response.status} ${JSON.stringify(code)}`);
        }
      }
    }
    expect(accepted).toEqual([]);
  });
});
