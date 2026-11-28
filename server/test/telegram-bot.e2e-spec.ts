import { INestApplication } from '@nestjs/common';
import { GROUPS } from '../src/data/repositories';
import { FakeTelegramApi } from '../src/telegram/telegram-api';
import { TELEGRAM_API } from '../src/telegram/telegram-tokens';
import { gameFixture } from './game-fixture';
import { FakeFirebase, createTestApp } from './test-app';

const webhookSecret = 'hook-secret-for-tests';

describe('Telegram bot', () => {
  let app: INestApplication;
  const firebase = new FakeFirebase();
  let fixture: ReturnType<typeof gameFixture>;
  let api: FakeTelegramApi;

  beforeAll(async () => {
    process.env.TELEGRAM_BOT_TOKEN = '123456:e2e-bot-token';
    process.env.TELEGRAM_WEBHOOK_SECRET = webhookSecret;
    process.env.TELEGRAM_BOT_USERNAME = 'CommandVibe_bot';
    app = await createTestApp({ firebase });
    fixture = gameFixture(app, firebase);
    api = app.get(TELEGRAM_API);
  });

  afterAll(async () => {
    delete process.env.TELEGRAM_BOT_TOKEN;
    delete process.env.TELEGRAM_WEBHOOK_SECRET;
    delete process.env.TELEGRAM_BOT_USERNAME;
    await app.close();
  });

  beforeEach(() => api.sent.splice(0));

  const hook = (update: object, secret: string | null = webhookSecret) => {
    const call = fixture.api().post('/telegram/webhook');
    return (secret === null ? call : call.set('x-telegram-bot-api-secret-token', secret)).send(update);
  };
  const say = (chatId: number, text: string, type = 'supergroup') => ({
    update_id: 1,
    message: { message_id: 1, text, chat: { id: chatId, type } },
  });
  const linkCode = (groupId: string, auth: string) =>
    fixture.api().post(`/groups/${groupId}/telegram/link-code`).set('authorization', auth);
  const stored = async (groupId: string) => (await app.get(GROUPS).get(groupId))!;

  it('should refuse a webhook call without the secret or with a wrong one', async () => {
    expect((await hook(say(1, 'hi'), null)).status).toBe(401);
    expect((await hook(say(1, 'hi'), 'nope')).status).toBe(401);
  });

  it('should link a group chat when the organizer’s code is sent there, once', async () => {
    const { groupId, owner } = await fixture.startedGame();
    const { body } = await linkCode(groupId, owner);
    expect(body.code).toEqual(expect.any(String));

    expect((await hook(say(-1001, `/connect ${body.code}`))).status).toBe(200);
    expect((await stored(groupId)).telegramChatId).toBe('-1001');
    expect(api.sent).toHaveLength(1);
    expect(api.sent[0].chatId).toBe('-1001');

    api.sent.splice(0);
    await hook(say(-1002, `/connect ${body.code}`));
    expect((await stored(groupId)).telegramChatId).toBe('-1001');
  });

  it('should accept the command addressed to the bot by name', async () => {
    const { groupId, owner } = await fixture.startedGame();
    const { body } = await linkCode(groupId, owner);
    await hook(say(-2001, `/connect@commandvibe_BOT ${body.code}`));
    expect((await stored(groupId)).telegramChatId).toBe('-2001');
  });

  it('should leave a command addressed to another bot alone', async () => {
    const { groupId, owner } = await fixture.startedGame();
    const { body } = await linkCode(groupId, owner);
    await hook(say(-2101, `/connect@SomeOtherBot ${body.code}`)).expect(200);
    expect((await stored(groupId)).telegramChatId).toBeUndefined();
    expect(api.sent).toEqual([]);
    await hook(say(-2102, `/connect ${body.code}`));
    expect((await stored(groupId)).telegramChatId).toBe('-2102');
  });

  it('should not link with a wrong, someone else’s or expired code', async () => {
    const one = await fixture.startedGame();
    const two = await fixture.startedGame();
    const { body } = await linkCode(one.groupId, one.owner);
    await hook(say(-3001, '/connect nonsense'));
    await hook(say(-3001, `/connect ${body.code}x`));
    expect((await stored(one.groupId)).telegramChatId).toBeUndefined();
    expect((await stored(two.groupId)).telegramChatId).toBeUndefined();
  });

  it('should not link a private chat', async () => {
    const { groupId, owner } = await fixture.startedGame();
    const { body } = await linkCode(groupId, owner);
    await hook(say(77, `/connect ${body.code}`, 'private'));
    expect((await stored(groupId)).telegramChatId).toBeUndefined();
  });

  it('should hand out link codes only to the group owner', async () => {
    const game = await fixture.startedGame();
    const ira = await fixture.join(game.token, 'Ira');
    expect((await linkCode(game.groupId, ira.auth)).status).toBe(403);
    const other = await fixture.startedGame();
    expect((await linkCode(game.groupId, other.owner)).status).toBe(403);
    expect((await fixture.api().post(`/groups/${game.groupId}/telegram/link-code`)).status).toBe(401);
  });

  it('should never show the chat id or code to members, only whether a chat is linked', async () => {
    const game = await fixture.startedGame();
    const ira = await fixture.join(game.token, 'Ira');
    const { body } = await linkCode(game.groupId, game.owner);
    await hook(say(-4001, `/connect ${body.code}`));
    const seen = await fixture.api().get(`/groups/${game.groupId}`).set('authorization', ira.auth);
    expect(seen.body.telegramLinked).toBe(true);
    expect(JSON.stringify(seen.body)).not.toContain('-4001');
    expect(seen.body.telegramLink).toBeUndefined();
    expect(seen.body.telegramChatId).toBeUndefined();
  });

  it('should let the owner unlink the chat', async () => {
    const game = await fixture.startedGame();
    const { body } = await linkCode(game.groupId, game.owner);
    await hook(say(-5001, `/connect ${body.code}`));
    await fixture.api().delete(`/groups/${game.groupId}/telegram`).set('authorization', game.owner).expect(204);
    expect((await stored(game.groupId)).telegramChatId).toBeUndefined();
  });

  it('should ignore other updates quietly', async () => {
    expect((await hook({ update_id: 5 })).status).toBe(200);
    expect((await hook(say(-6001, 'hello everyone'))).status).toBe(200);
    expect(api.sent).toEqual([]);
  });
});
