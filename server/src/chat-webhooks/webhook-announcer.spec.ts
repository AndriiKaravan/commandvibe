import { Logger } from '@nestjs/common';
import { createMemoryRepositories } from '../data/memory/memory-repositories';
import { Group, defaultGroupSettings } from '../data/models';
import { UrlSealer } from './sealing';
import { WebhookAnnouncer } from './webhook-announcer';
import { FakeWebhookSender } from './webhook-sender';

const url = 'https://hooks.slack.com/services/T000/B000/secretXYZ';
const minute = 60_000;

describe('WebhookAnnouncer', () => {
  let repos: ReturnType<typeof createMemoryRepositories>;
  let sender: FakeWebhookSender;
  let now: Date;
  let announcer: WebhookAnnouncer;
  const sealer = new UrlSealer(Buffer.alloc(32, 3));

  const group = (overrides: Partial<Group> = {}): Group => ({
    id: 'g1',
    ownerUid: 'u1',
    name: 'Office Game',
    timezone: 'Europe/Kyiv',
    status: 'active',
    settings: { ...defaultGroupSettings },
    inviteTokenHash: 'h',
    inviteClosed: false,
    createdAt: new Date(),
    chatWebhook: { kind: 'slack', sealed: sealer.seal(url), hint: 'hooks.slack.com…/tXYZ', failures: 0 },
    ...overrides,
  });

  const stored = async () => (await repos.groups.get('g1'))!;

  beforeEach(async () => {
    repos = createMemoryRepositories();
    sender = new FakeWebhookSender();
    // Midday in Kyiv.
    now = new Date('2026-12-03T10:00:00Z');
    announcer = new WebhookAnnouncer(repos.groups, sender, sealer, () => new Date(now), 'https://app.test');
    await repos.groups.create(group());
  });

  it('should send the news to the opened link at once', async () => {
    await announcer.dayOpened('g1', 2);

    expect(sender.sent).toHaveLength(1);
    expect(sender.sent[0]).toMatchObject({ kind: 'slack', url, language: 'uk' });
    expect(sender.sent[0].news.text).toContain('День 3');
    expect(sender.sent[0].news.url).toBe('https://app.test');
  });

  it('should stay silent for a group without a webhook', async () => {
    await repos.groups.update('g1', { chatWebhook: undefined });
    await announcer.photosRevealed('g1', 0);
    expect(sender.sent).toHaveLength(0);
  });

  it('should hold news over the quiet hours till 08:00 and send it then', async () => {
    now = new Date('2026-12-03T21:00:00Z'); // 23:00 in Kyiv
    await announcer.dayOpened('g1', 0);
    await announcer.photosRevealed('g1', 0);
    expect(sender.sent).toHaveLength(0);
    const queue = (await stored()).chatWebhook?.queue;
    expect(queue?.sendAt).toEqual(new Date('2026-12-04T06:00:00Z'));
    expect(queue?.items).toHaveLength(2);

    now = new Date('2026-12-04T06:00:00Z');
    await announcer.flush(now);
    expect(sender.sent.map((s) => s.news.text)).toEqual([
      '🎯 День 1: відкрито нове завдання!',
      '📸 День 1: фото розкрито',
    ]);
    expect((await stored()).chatWebhook?.queue).toBeUndefined();
  });

  it('should retry a failed send after 1 and 5 minutes, then turn the webhook off for the organizer to see', async () => {
    sender.failing = true;
    await announcer.dayOpened('g1', 0);
    expect((await stored()).chatWebhook).toMatchObject({ failures: 1 });
    expect((await stored()).chatWebhook?.queue?.sendAt).toEqual(new Date(now.getTime() + minute));

    now = new Date(now.getTime() + minute);
    await announcer.flush(now);
    expect((await stored()).chatWebhook).toMatchObject({ failures: 2 });
    expect((await stored()).chatWebhook?.queue?.sendAt).toEqual(new Date(now.getTime() + 5 * minute));

    now = new Date(now.getTime() + 5 * minute);
    await announcer.flush(now);
    const group = await stored();
    expect(group.chatWebhook).toBeUndefined();
    expect(group.chatWebhookLostAt).toEqual(now);
  });

  it('should keep the order: news that comes while others wait joins the line', async () => {
    sender.failing = true;
    await announcer.dayOpened('g1', 0);
    sender.failing = false;
    await announcer.photosRevealed('g1', 0);
    expect(sender.sent).toHaveLength(0);

    now = new Date(now.getTime() + minute);
    await announcer.flush(now);
    expect(sender.sent.map((s) => s.news.text)).toEqual([
      '🎯 День 1: відкрито нове завдання!',
      '📸 День 1: фото розкрито',
    ]);
    expect((await stored()).chatWebhook).toMatchObject({ failures: 0 });
    expect((await stored()).chatWebhook?.queue).toBeUndefined();
  });

  it('should start counting again after a send that worked', async () => {
    await repos.groups.update('g1', { chatWebhook: { ...(await stored()).chatWebhook!, failures: 2 } });
    await announcer.dayOpened('g1', 0);
    expect((await stored()).chatWebhook?.failures).toBe(0);
  });

  it('should keep at most ten pieces of news waiting', async () => {
    now = new Date('2026-12-03T21:00:00Z');
    for (let day = 0; day < 14; day++) {
      await announcer.dayOpened('g1', day);
    }
    const items = (await stored()).chatWebhook?.queue?.items ?? [];
    expect(items).toHaveLength(10);
    expect(items[9].text).toContain('День 14');
  });

  it('should skip a group deleted while its news waited', async () => {
    sender.failing = true;
    await announcer.dayOpened('g1', 0);
    const due = await repos.groups.listWebhookDue(new Date(now.getTime() + minute));
    await repos.groups.delete('g1');
    jest.spyOn(repos.groups, 'listWebhookDue').mockResolvedValue(due);
    await expect(announcer.flush(new Date(now.getTime() + minute))).resolves.toBeUndefined();
    expect(await repos.groups.get('g1')).toBeUndefined();
  });

  describe('while a send is still on its way', () => {
    let release: () => void;
    const holdSends = () => {
      sender.gate = new Promise<void>((resolve) => (release = resolve));
    };

    it('should not bring back a webhook the organizer removed meanwhile', async () => {
      sender.failing = true;
      holdSends();
      const sending = announcer.dayOpened('g1', 0);
      await new Promise((resolve) => setImmediate(resolve));
      await repos.groups.update('g1', { chatWebhook: undefined });
      release();
      await sending;

      expect((await stored()).chatWebhook).toBeUndefined();
    });

    it('should leave alone a new link the organizer set meanwhile', async () => {
      sender.failing = true;
      holdSends();
      const sending = announcer.dayOpened('g1', 0);
      await new Promise((resolve) => setImmediate(resolve));
      const fresh = {
        kind: 'teams' as const,
        sealed: sealer.seal('https://a.webhook.office.com/x'),
        hint: 'n',
        failures: 0,
      };
      await repos.groups.update('g1', { chatWebhook: fresh });
      release();
      await sending;

      expect((await stored()).chatWebhook).toEqual(fresh);
    });

    it('should keep news that joined the line while the line was being sent', async () => {
      now = new Date('2026-12-03T21:00:00Z');
      await announcer.dayOpened('g1', 0);
      now = new Date('2026-12-04T06:00:00Z');
      holdSends();
      const flushing = announcer.flush(now);
      await new Promise((resolve) => setImmediate(resolve));
      await announcer.photosRevealed('g1', 0);
      release();
      await flushing;

      expect((await stored()).chatWebhook?.queue?.items.map((item) => item.text)).toEqual(['📸 День 1: фото розкрито']);
    });

    it('should send held news once when two ticks overlap', async () => {
      now = new Date('2026-12-03T21:00:00Z');
      await announcer.dayOpened('g1', 0);
      now = new Date('2026-12-04T06:00:00Z');
      holdSends();
      const first = announcer.flush(now);
      await new Promise((resolve) => setImmediate(resolve));
      const second = announcer.flush(new Date(now.getTime() + minute));
      release();
      await Promise.all([first, second]);

      expect(sender.sent).toHaveLength(1);
    });
  });

  it('should never write the link into the logs', async () => {
    const lines: string[] = [];
    for (const level of ['log', 'warn', 'error', 'debug'] as const) {
      jest.spyOn(Logger.prototype, level).mockImplementation((...args: unknown[]) => {
        lines.push(args.map(String).join(' '));
      });
    }
    sender.failing = true;
    await announcer.dayOpened('g1', 0);
    for (let step = 1; step <= 2; step++) {
      now = new Date(now.getTime() + 10 * minute);
      await announcer.flush(now);
    }
    await repos.groups.update('g1', { chatWebhook: { ...group().chatWebhook!, sealed: 'v1.broken.x.y' } });
    await announcer.dayOpened('g1', 1);
    expect(lines.length).toBeGreaterThan(0);
    expect(lines.join('\n')).not.toContain('secretXYZ');
    expect(lines.join('\n')).not.toContain('hooks.slack.com');
  });
});
