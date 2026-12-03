import { INestApplication } from '@nestjs/common';
import { WEBHOOK_SENDER, FakeWebhookSender } from '../src/chat-webhooks/webhook-sender';
import { GROUPS } from '../src/data/repositories';
import { CHAT_ANNOUNCER, ChatAnnouncer } from '../src/notifications/chat-announcer';
import * as quietHours from '../src/notifications/quiet-hours';
import { FakeTelegramApi } from '../src/telegram/telegram-api';
import { TELEGRAM_API } from '../src/telegram/telegram-tokens';
import { gameFixture } from './game-fixture';
import { FakeFirebase, createTestApp } from './test-app';

const slack = 'https://hooks.slack.com/services/T000/B000/secretXYZ';

describe('Group news in Slack and Teams', () => {
  let app: INestApplication;
  const firebase = new FakeFirebase();
  let fixture: ReturnType<typeof gameFixture>;
  let sender: FakeWebhookSender;

  beforeAll(async () => {
    app = await createTestApp({ firebase });
    fixture = gameFixture(app, firebase);
    sender = app.get(WEBHOOK_SENDER);
    jest.spyOn(quietHours, 'inQuietHours').mockReturnValue(false);
  });

  afterAll(async () => {
    jest.restoreAllMocks();
    await app.close();
  });

  beforeEach(() => {
    sender.sent.splice(0);
    sender.failing = false;
  });

  const hook = (groupId: string, auth: string) => ({
    get: () => fixture.api().get(`/groups/${groupId}/chat-webhook`).set('authorization', auth),
    put: (body: object) => fixture.api().put(`/groups/${groupId}/chat-webhook`).set('authorization', auth).send(body),
    test: () => fixture.api().post(`/groups/${groupId}/chat-webhook/test`).set('authorization', auth),
    remove: () => fixture.api().delete(`/groups/${groupId}/chat-webhook`).set('authorization', auth),
  });

  it('should let the organizer set, try and remove a webhook, showing only a hint of it', async () => {
    const { groupId, owner } = await fixture.startedGame();
    const mine = hook(groupId, owner);
    expect((await mine.get()).body).toEqual({});

    const set = await mine.put({ kind: 'slack', url: slack });
    expect(set.status).toBe(200);
    expect(set.body).toEqual({ kind: 'slack', hint: 'hooks.slack.com…/tXYZ' });
    expect((await mine.get()).body).toEqual({ kind: 'slack', hint: 'hooks.slack.com…/tXYZ' });

    expect((await mine.test()).status).toBe(204);
    expect(sender.sent).toHaveLength(1);
    expect(sender.sent[0]).toMatchObject({ kind: 'slack', url: slack });
    expect(sender.sent[0].news.text).toContain('Office');

    sender.failing = true;
    const failed = await mine.test();
    expect([failed.status, failed.body.message]).toEqual([502, 'webhook_failed']);
    expect((await app.get(GROUPS).get(groupId))!.chatWebhook?.failures).toBe(0);

    expect((await mine.remove()).status).toBe(204);
    expect((await mine.get()).body).toEqual({});
  });

  it('should never give the link back, nor keep it readable in storage', async () => {
    const { groupId, owner } = await fixture.startedGame();
    await hook(groupId, owner).put({ kind: 'slack', url: slack }).expect(200);

    const view = await fixture.api().get(`/groups/${groupId}`).set('authorization', owner);
    expect(JSON.stringify(view.body)).not.toContain('secretXYZ');
    expect(JSON.stringify(view.body)).not.toContain('sealed');
    expect(view.body.chatWebhookKind).toBe('slack');
    const stored = (await app.get(GROUPS).get(groupId))!;
    expect(JSON.stringify(stored)).not.toContain('secretXYZ');
  });

  it('should refuse links to other hosts and links of the other service', async () => {
    const { groupId, owner } = await fixture.startedGame();
    const mine = hook(groupId, owner);
    const evil = await mine.put({ kind: 'slack', url: 'https://hooks.slack.com.evil.com/x' });
    expect([evil.status, evil.body.message]).toEqual([400, 'invalid_webhook_url']);
    const wrong = await mine.put({ kind: 'teams', url: slack });
    expect([wrong.status, wrong.body.message]).toEqual([400, 'wrong_kind']);
    const empty = await mine.test();
    expect([empty.status, empty.body.message]).toEqual([404, 'no_webhook']);
  });

  it('should keep the webhook to the group owner, telling others nothing about the body', async () => {
    const { groupId, owner, token } = await fixture.startedGame();
    const other = await fixture.startedGame();
    const ira = await fixture.join(token, 'Ira');
    expect((await hook(groupId, ira.auth).put({ kind: 'x' })).status).toBe(403);
    expect((await hook(groupId, other.owner).put({ kind: 'x' })).status).toBe(403);
    expect((await hook(groupId, other.owner).get()).status).toBe(403);
    expect((await hook(groupId, owner).get()).status).toBe(200);
  });

  it('should send the group news to both the Telegram chat and the webhook', async () => {
    const { groupId, owner } = await fixture.startedGame();
    await hook(groupId, owner).put({ kind: 'slack', url: slack }).expect(200);
    await app.get(GROUPS).update(groupId, { telegramChatId: '-100' });
    const telegram: FakeTelegramApi = app.get(TELEGRAM_API);
    telegram.sent.splice(0);

    await app.get<ChatAnnouncer>(CHAT_ANNOUNCER).photosRevealed(groupId, 0);

    expect(telegram.sent.map((m) => m.chatId)).toEqual(['-100']);
    expect(sender.sent).toHaveLength(1);
    expect(sender.sent[0].news.text).toContain('День 1');
  });
});

describe('Group news in Slack and Teams without the key', () => {
  it('should be off: the routes answer 404', async () => {
    const firebase = new FakeFirebase();
    const app = await createTestApp({ firebase, webhooksOff: true });
    try {
      const fixture = gameFixture(app, firebase);
      const { groupId, owner } = await fixture.startedGame();
      const response = await fixture
        .api()
        .put(`/groups/${groupId}/chat-webhook`)
        .set('authorization', owner)
        .send({ kind: 'slack', url: slack });
      expect(response.status).toBe(404);
    } finally {
      await app.close();
    }
  });
});
