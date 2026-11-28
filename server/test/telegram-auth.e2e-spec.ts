import { INestApplication } from '@nestjs/common';
import { createHmac } from 'node:crypto';
import request from 'supertest';
import { MEMBERS, MemberRepository } from '../src/data/repositories';
import { gameFixture } from './game-fixture';
import { FakeFirebase, createTestApp } from './test-app';

const botToken = '123456:e2e-bot-token';

function initDataFor(userId: number, token = botToken): string {
  const fields: Record<string, string> = {
    auth_date: String(Math.floor(Date.now() / 1000)),
    query_id: 'AAH',
    user: JSON.stringify({ id: userId, first_name: 'Tg' }),
  };
  const check = Object.entries(fields)
    .sort(([a], [b]) => (a < b ? -1 : 1))
    .map(([k, v]) => `${k}=${v}`)
    .join('\n');
  const secret = createHmac('sha256', 'WebAppData').update(token).digest();
  const hash = createHmac('sha256', secret).update(check).digest('hex');
  return new URLSearchParams({ ...fields, hash }).toString();
}

describe('Telegram Mini App sign-in', () => {
  let app: INestApplication;
  const firebase = new FakeFirebase();
  let fixture: ReturnType<typeof gameFixture>;

  beforeAll(async () => {
    process.env.TELEGRAM_BOT_TOKEN = botToken;
    app = await createTestApp({ firebase });
    fixture = gameFixture(app, firebase);
  });

  afterAll(async () => {
    delete process.env.TELEGRAM_BOT_TOKEN;
    await app.close();
  });

  const login = (token: string, initData: string) => fixture.api().post('/auth/telegram').send({ token, initData });
  const join = (token: string, name: string, initData?: string) =>
    fixture
      .api()
      .post('/join')
      .send({ consent: { version: 'test' }, token, displayName: name, telegram: initData ? { initData } : undefined });

  it('should bind a Telegram user at join and sign them in later without a PIN', async () => {
    const { token } = await fixture.startedGame();
    const joined = await join(token, 'Ira', initDataFor(1001));
    expect(joined.status).toBe(201);

    const again = await login(token, initDataFor(1001));
    expect(again.status).toBe(201);
    expect(again.body.member).toMatchObject({ id: joined.body.member.id, displayName: 'Ira' });
    const me = await fixture.api().get('/me').set('authorization', `Bearer ${again.body.accessToken}`);
    expect(me.status).toBe(200);
  });

  it('should say a stranger is not linked yet, so the app can ask for a name', async () => {
    const { token } = await fixture.startedGame();
    const response = await login(token, initDataFor(2002));
    expect(response.status).toBe(404);
    expect(response.body.message).toBe('telegram_unlinked');
  });

  it('should refuse data signed by someone else', async () => {
    const { token } = await fixture.startedGame();
    expect((await login(token, initDataFor(1, '999:other'))).status).toBe(401);
    expect((await login(token, '')).status).toBe(401);
  });

  it('should let a person join without binding Telegram when the Telegram data does not verify', async () => {
    const { token } = await fixture.startedGame();
    const joined = await join(token, 'Eve', initDataFor(8008, '999:other'));
    expect(joined.status).toBe(201);
    expect((await login(token, initDataFor(8008))).status).toBe(404);
  });

  it('should sign in with the right PIN even when the Telegram data is stale, without binding it', async () => {
    const { token } = await fixture.startedGame();
    const joined = await join(token, 'Ira');
    await fixture
      .api()
      .put('/me/pin')
      .set('authorization', `Bearer ${joined.body.accessToken}`)
      .send({ pin: '1357' })
      .expect(204);
    const right = await fixture
      .api()
      .post('/join/returning')
      .send({ token, displayName: 'Ira', pin: '1357', telegram: { initData: initDataFor(9009, '999:other') } });
    expect(right.status).toBe(201);
    expect((await login(token, initDataFor(9009))).status).toBe(404);
  });

  it('should not let one Telegram user join the same group twice', async () => {
    const { token } = await fixture.startedGame();
    expect((await join(token, 'Ira', initDataFor(3003))).status).toBe(201);
    const second = await join(token, 'Ira2', initDataFor(3003));
    expect(second.status).toBe(409);
    expect(second.body.message).toBe('telegram_taken');
  });

  it('should keep a Telegram user in two groups apart', async () => {
    const one = await fixture.startedGame();
    const other = await fixture.startedGame();
    const first = await join(one.token, 'Ira', initDataFor(4004));
    const second = await join(other.token, 'Ira', initDataFor(4004));
    expect(first.status).toBe(201);
    expect(second.status).toBe(201);
    expect((await login(other.token, initDataFor(4004))).body.member.id).toBe(second.body.member.id);
  });

  it('should bind Telegram to a member who joined with a PIN, once the right PIN is given', async () => {
    const { token } = await fixture.startedGame();
    const joined = await join(token, 'Ira');
    await fixture
      .api()
      .put('/me/pin')
      .set('authorization', `Bearer ${joined.body.accessToken}`)
      .send({ pin: '1357' })
      .expect(204);
    expect((await login(token, initDataFor(6006))).status).toBe(404);

    const wrong = await fixture
      .api()
      .post('/join/returning')
      .send({ token, displayName: 'Ira', pin: '0000', telegram: { initData: initDataFor(6006) } });
    expect(wrong.status).toBe(401);
    expect((await login(token, initDataFor(6006))).status).toBe(404);

    const right = await fixture
      .api()
      .post('/join/returning')
      .send({ token, displayName: 'Ira', pin: '1357', telegram: { initData: initDataFor(6006) } });
    expect(right.status).toBe(201);
    const again = await login(token, initDataFor(6006));
    expect(again.status).toBe(201);
    expect(again.body.member.id).toBe(joined.body.member.id);
  });

  it('should not bind a Telegram user who already belongs to another member of the group', async () => {
    const { token } = await fixture.startedGame();
    await join(token, 'Ira', initDataFor(7007));
    const taras = await join(token, 'Taras');
    await fixture
      .api()
      .put('/me/pin')
      .set('authorization', `Bearer ${taras.body.accessToken}`)
      .send({ pin: '2468' })
      .expect(204);
    const attempt = await fixture
      .api()
      .post('/join/returning')
      .send({ token, displayName: 'Taras', pin: '2468', telegram: { initData: initDataFor(7007) } });
    expect(attempt.status).toBe(409);
    expect(attempt.body.message).toBe('telegram_taken');
  });

  it('should drop the Telegram binding when the organizer resets the PIN or removes the member', async () => {
    const { token, owner, groupId } = await fixture.startedGame();
    const ira = await join(token, 'Ira', initDataFor(5105));
    const taras = await join(token, 'Taras', initDataFor(5106));

    await fixture
      .api()
      .post(`/groups/${groupId}/members/${ira.body.member.id}/reset-pin`)
      .set('authorization', owner)
      .expect(204);
    await fixture
      .api()
      .post(`/groups/${groupId}/members/${taras.body.member.id}/remove`)
      .set('authorization', owner)
      .expect(204);

    expect((await login(token, initDataFor(5105))).status).toBe(404);
    const members = await app.get<MemberRepository>(MEMBERS).list(groupId);
    expect(members.filter((m) => m.telegramUserId !== undefined)).toEqual([]);
  });

  it('should answer 404 when no bot is configured', async () => {
    delete process.env.TELEGRAM_BOT_TOKEN;
    const bare = await createTestApp({ firebase });
    try {
      const { token } = await gameFixture(bare, firebase).startedGame();
      const result = await request(bare.getHttpServer())
        .post('/auth/telegram')
        .send({ token, initData: initDataFor(1) });
      expect(result.status).toBe(404);
    } finally {
      await bare.close();
      process.env.TELEGRAM_BOT_TOKEN = botToken;
    }
  });
});
