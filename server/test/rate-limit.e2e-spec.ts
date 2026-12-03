import { INestApplication } from '@nestjs/common';
import { gameFixture } from './game-fixture';
import { FakeFirebase, createTestApp } from './test-app';

describe('Rate limits', () => {
  let app: INestApplication;
  const firebase = new FakeFirebase();
  let fixture: ReturnType<typeof gameFixture>;

  // A fresh app per test: the counters live in the app.
  beforeEach(async () => {
    app = await createTestApp({ firebase, rateLimits: true });
    fixture = gameFixture(app, firebase);
  });

  afterEach(async () => {
    await app.close();
  });

  it('should limit the questions about the groups of an account', async () => {
    const statuses: number[] = [];
    for (let index = 0; index < 21; index++) {
      statuses.push((await fixture.api().post('/join/account/groups').send({ idToken: 'nope' })).status);
    }
    expect(statuses.slice(0, 20).every((status) => status === 401)).toBe(true);
    expect(statuses[20]).toBe(429);
  });

  it('should stop a script joining from one address and say when to come back', async () => {
    const game = await fixture.startedGame();
    const statuses: number[] = [];
    for (let index = 0; index < 21; index++) {
      const response = await fixture
        .api()
        .post('/join')
        .send({ consent: { version: 'test' }, token: game.token, displayName: `Bot ${index}` });
      statuses.push(response.status);
    }
    expect(statuses.slice(0, 20).every((status) => status === 201)).toBe(true);
    const refused = await fixture
      .api()
      .post('/join')
      .send({ consent: { version: 'test' }, token: game.token, displayName: 'Bot more' });
    expect(refused.status).toBe(429);
    expect(refused.body.message).toBe('rate_limited');
    expect(Number(refused.headers['retry-after'])).toBeGreaterThan(0);
  });

  it('should count a signed-in player by session: a flood of comments stops, another player is not affected', async () => {
    const game = await fixture.startedGame();
    const [ira, taras] = [await fixture.join(game.token, 'Ira'), await fixture.join(game.token, 'Taras')];
    await fixture.submit(game.groupId, ira);
    await fixture.submit(game.groupId, taras);
    const comment = (auth: string) =>
      fixture
        .api()
        .post(`/groups/${game.groupId}/days/0/submissions/${ira.memberId}/comments`)
        .set('authorization', auth)
        .send({ text: 'ok' });
    for (let index = 0; index < 30; index++) {
      expect((await comment(taras.auth)).status).toBe(201);
    }
    expect((await comment(taras.auth)).status).toBe(429);
    expect((await comment(ira.auth)).status).toBe(201);
  });

  it('should stop a flood of caption changes, each of which reloads the photos of everyone', async () => {
    const game = await fixture.startedGame();
    const ira = await fixture.join(game.token, 'Ira');
    const version = (await fixture.submit(game.groupId, ira)).body.version as string;
    const change = () =>
      fixture
        .api()
        .put(`/groups/${game.groupId}/days/0/submission/caption`)
        .set('authorization', ira.auth)
        .send({ caption: 'ok', version });
    for (let index = 0; index < 30; index++) {
      expect((await change()).status).toBe(200);
    }
    expect((await change()).status).toBe(429);
  });
});
