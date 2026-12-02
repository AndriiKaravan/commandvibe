import { INestApplication } from '@nestjs/common';
import { createHmac } from 'node:crypto';
import { GROUPS, MEMBERS } from '../src/data/repositories';
import * as quietHours from '../src/notifications/quiet-hours';
import { FakeTelegramApi } from '../src/telegram/telegram-api';
import { TELEGRAM_API } from '../src/telegram/telegram-tokens';
import { gameFixture } from './game-fixture';
import { FakeFirebase, createTestApp } from './test-app';

const webhookSecret = 'hook-secret-for-tests';

function initDataFor(userId: number): string {
  const fields: Record<string, string> = {
    auth_date: String(Math.floor(Date.now() / 1000)),
    query_id: 'AAH',
    user: JSON.stringify({ id: userId, first_name: 'Tg' }),
  };
  const check = Object.entries(fields)
    .sort(([a], [b]) => (a < b ? -1 : 1))
    .map(([k, v]) => `${k}=${v}`)
    .join('\n');
  const secret = createHmac('sha256', 'WebAppData').update('123456:e2e-bot-token').digest();
  const hash = createHmac('sha256', secret).update(check).digest('hex');
  return new URLSearchParams({ ...fields, hash }).toString();
}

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

  describe('/connect where it does not belong or does not work', () => {
    it('should tell a private chat to send it in the group chat instead', async () => {
      await hook(say(700, '/connect ABCD1234', 'private'));

      expect(api.sent).toHaveLength(1);
      expect(api.sent[0].chatId).toBe('700');
      expect(api.sent[0].text).toMatch(/групи.*\/connect КОД/s);
      expect(api.sent[0].text).toMatch(/group chat.*\/connect CODE/s);
      expect(api.sent[0].text).toContain('@CommandVibe_bot');
    });

    it('should give the same hint for /connect with no code, in a private chat and in a group', async () => {
      await hook(say(701, '/connect', 'private'));
      await hook(say(-701, '/connect@CommandVibe_bot', 'supergroup'));

      expect(api.sent.map((m) => m.chatId)).toEqual(['701', '-701']);
      expect(api.sent.every((m) => m.text.includes('/connect КОД'))).toBe(true);
    });

    it('should say where to get a new code when the code is not valid in a group', async () => {
      await hook(say(-702, '/connect WRONGCODE', 'supergroup'));

      expect(api.sent).toHaveLength(1);
      expect(api.sent[0].text).toContain('Запросити → Telegram');
      expect(api.sent[0].text).toContain('Invite → Telegram');
    });

    it('should accept a code the keyboard capitalised', async () => {
      const { groupId, owner } = await fixture.startedGame();
      const code = (await linkCode(groupId, owner)).body.code as string;

      await hook(say(-706, `/CONNECT ${code.toUpperCase()}`, 'supergroup'));

      expect(api.sent[0].text).toContain('Готово');
      expect((await stored(groupId)).telegramChatId).toBe('-706');
    });

    it('should leave a valid code unspent when it is sent in a private chat', async () => {
      const { groupId, owner } = await fixture.startedGame();
      const code = (await linkCode(groupId, owner)).body.code as string;

      await hook(say(707, `/connect ${code}`, 'private'));
      expect((await stored(groupId)).telegramChatId).toBeUndefined();
      await hook(say(-707, `/connect ${code}`, 'supergroup'));

      expect((await stored(groupId)).telegramChatId).toBe('-707');
    });

    it('should stop answering a group that floods /connect', async () => {
      for (let i = 0; i < 12; i++) {
        await hook(say(-708, '/connect', 'supergroup'));
      }

      expect(api.sent).toHaveLength(8);
    });

    it('should leave /connect for another bot alone, in both chats', async () => {
      await hook(say(703, '/connect@OtherBot', 'private'));
      await hook(say(704, '/connect@OtherBot ABCD1234', 'private'));
      await hook(say(-705, '/connect@OtherBot ABCD1234', 'supergroup'));

      expect(api.sent).toEqual([]);
    });
  });

  describe('a plain /start in a private chat', () => {
    it('should greet in both languages and offer the Mini App and the way to a group', async () => {
      expect((await hook(say(555, '/start', 'private'))).status).toBe(200);

      expect(api.sent).toHaveLength(1);
      const [greeting] = api.sent;
      expect(greeting.chatId).toBe('555');
      expect(greeting.text).toContain('CommandVibe');
      expect(greeting.text).toMatch(/Привіт|Вітаю/);
      expect(greeting.text).toMatch(/Welcome|Hi/);
      expect(greeting.text).toContain('/connect');
      expect(greeting.button).toEqual({
        text: expect.stringContaining('Open'),
        url: 'https://t.me/CommandVibe_bot/play',
      });
    });

    it('should answer /help and /start@CommandVibe_bot the same way, and ignore another bot', async () => {
      await hook(say(556, '/help', 'private'));
      await hook(say(557, '/start@CommandVibe_bot', 'private'));
      await hook(say(558, '/start@OtherBot', 'private'));
      await hook(say(560, '/START', 'private'));

      expect(api.sent.map((m) => m.chatId)).toEqual(['556', '557', '560']);
    });

    it('should stay quiet in a group, where the bot only takes /connect', async () => {
      await hook(say(-100, '/start', 'supergroup'));

      expect(api.sent).toEqual([]);
    });

    it('should not take the place of a personal link: /start with a code still links', async () => {
      await hook(say(559, '/start not-a-real-code', 'private'));

      expect(api.sent).toHaveLength(1);
      expect(api.sent[0].text).toContain('недійсне');
      expect(api.sent[0].button).toBeUndefined();
    });
  });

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

  describe('personal messages', () => {
    const dmLink = (groupId: string, auth: string) =>
      fixture.api().post(`/groups/${groupId}/me/telegram-dm`).set('authorization', auth);
    const startParam = (url: string) => new URL(url).searchParams.get('start')!;

    it('should link a private chat from the member’s link and confirm it there', async () => {
      const { groupId, token } = await fixture.startedGame();
      const ira = await fixture.join(token, 'Ira');
      const issued = await dmLink(groupId, ira.auth);
      expect(issued.status).toBe(201);
      expect(issued.body.url).toMatch(/^https:\/\/t\.me\/CommandVibe_bot\?start=d_/);
      const param = startParam(issued.body.url);
      expect(param.length).toBeLessThanOrEqual(64);

      await hook(say(555, `/start ${param}`, 'private')).expect(200);

      const member = (await app.get(MEMBERS).get(groupId, ira.memberId))!;
      expect(member.telegramDm?.chatId).toBe('555');
      expect(api.sent.map((m) => m.chatId)).toEqual(['555']);
      // The link works once.
      await hook(say(777, `/start ${param}`, 'private')).expect(200);
      expect((await app.get(MEMBERS).get(groupId, ira.memberId))!.telegramDm?.chatId).toBe('555');
    });

    it('should send personal news privately and stop after unlinking', async () => {
      const { groupId, token } = await fixture.startedGame();
      const ira = await fixture.join(token, 'Ira');
      const oleh = await fixture.join(token, 'Oleh');
      const param = startParam((await dmLink(groupId, ira.auth)).body.url);
      await hook(say(888, `/start ${param}`, 'private')).expect(200);
      api.sent.splice(0);
      // Outside the quiet hours, whatever the clock of the machine running the tests.
      const daytime = jest.spyOn(quietHours, 'inQuietHours').mockReturnValue(false);

      await fixture.api().post(`/groups/${groupId}/nudge`).set('authorization', oleh.auth).expect(201);
      daytime.mockRestore();
      expect(api.sent.filter((m) => m.chatId === '888')).toHaveLength(1);
      expect(api.sent[0].text).toContain('штурхнули');

      const settings = await fixture
        .api()
        .get(`/groups/${groupId}/me/notification-settings`)
        .set('authorization', ira.auth)
        .expect(200);
      expect(settings.body.telegramLinked).toBe(true);
      await fixture.api().delete(`/groups/${groupId}/me/telegram-dm`).set('authorization', ira.auth).expect(204);
      expect((await app.get(MEMBERS).get(groupId, ira.memberId))!.telegramDm).toBeUndefined();
    });

    it('should open the Mini App from the private message, not a page that has no session', async () => {
      const { groupId, token } = await fixture.startedGame();
      const ira = await fixture.join(token, 'Ira');
      const oleh = await fixture.join(token, 'Oleh');
      const param = startParam((await dmLink(groupId, ira.auth)).body.url);
      await hook(say(889, `/start ${param}`, 'private')).expect(200);
      api.sent.splice(0);
      const daytime = jest.spyOn(quietHours, 'inQuietHours').mockReturnValue(false);

      await fixture.api().post(`/groups/${groupId}/nudge`).set('authorization', oleh.auth).expect(201);
      daytime.mockRestore();

      const message = api.sent.find((m) => m.chatId === '889')!;
      expect(message.button?.url).toBe(`https://t.me/CommandVibe_bot/play?startapp=${token}`);
      expect(message.text).not.toContain('http');
    });

    it('should not sign in from the Mini App a person who only pressed Start for the private chat', async () => {
      const { groupId, token } = await fixture.startedGame();
      const ira = await fixture.join(token, 'Ira');
      const param = startParam((await dmLink(groupId, ira.auth)).body.url);
      await hook(say(890, `/start ${param}`, 'private')).expect(200);

      const login = await fixture
        .api()
        .post('/auth/telegram')
        .send({ token, initData: initDataFor(890) });

      // The one-time link may have been forwarded: a linked chat only receives reminders, it does not sign in.
      expect(login.status).toBe(404);
      const stranger = await fixture
        .api()
        .post('/auth/telegram')
        .send({ token, initData: initDataFor(891) });
      expect(stranger.status).toBe(404);
    });

    it('should write privately in the group language', async () => {
      const { owner, groupId, token } = await fixture.startedGame();
      await fixture
        .api()
        .patch(`/groups/${groupId}/settings`)
        .set('authorization', owner)
        .send({ language: 'en' })
        .expect(204);
      const ira = await fixture.join(token, 'Ira');
      const oleh = await fixture.join(token, 'Oleh');
      const param = startParam((await dmLink(groupId, ira.auth)).body.url);
      await hook(say(4321, `/start ${param}`, 'private')).expect(200);
      api.sent.splice(0);
      const daytime = jest.spyOn(quietHours, 'inQuietHours').mockReturnValue(false);

      await fixture.api().post(`/groups/${groupId}/nudge`).set('authorization', oleh.auth).expect(201);
      daytime.mockRestore();

      const text = api.sent.find((m) => m.chatId === '4321')?.text ?? '';
      expect(text).toContain('nudged');
      expect(text).not.toMatch(/[А-Яа-яІіЇїЄє]/);
    });

    it('should forget the private chat when the member is removed', async () => {
      const { owner, groupId, token } = await fixture.startedGame();
      const ira = await fixture.join(token, 'Ira');
      const param = startParam((await dmLink(groupId, ira.auth)).body.url);
      await hook(say(1234, `/start ${param}`, 'private')).expect(200);

      await fixture
        .api()
        .post(`/groups/${groupId}/members/${ira.memberId}/remove`)
        .set('authorization', owner)
        .expect(204);

      expect((await app.get(MEMBERS).get(groupId, ira.memberId))!.telegramDm).toBeUndefined();
    });

    it('should ignore a start code sent in a group chat or made up', async () => {
      const { groupId, token } = await fixture.startedGame();
      const ira = await fixture.join(token, 'Ira');
      const param = startParam((await dmLink(groupId, ira.auth)).body.url);
      await hook(say(-1002, `/start ${param}`, 'supergroup')).expect(200);
      await hook(say(999, `/start d_${groupId}_${ira.memberId}_wrongwrongwrong1`, 'private')).expect(200);
      expect((await app.get(MEMBERS).get(groupId, ira.memberId))!.telegramDm).toBeUndefined();
    });
  });
});
