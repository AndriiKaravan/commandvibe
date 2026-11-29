import { createMemoryRepositories } from '../data/memory/memory-repositories';
import { Group, defaultGroupSettings } from '../data/models';
import { FakeTelegramApi } from './telegram-api';
import { TelegramAnnouncer } from './telegram-announcer';

describe('TelegramAnnouncer', () => {
  let repos: ReturnType<typeof createMemoryRepositories>;
  let api: FakeTelegramApi;
  let now: Date;
  let announcer: TelegramAnnouncer;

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
    telegramChatId: '-100',
    ...overrides,
  });

  beforeEach(async () => {
    repos = createMemoryRepositories();
    api = new FakeTelegramApi();
    // Midday in Kyiv.
    now = new Date('2026-12-03T10:00:00Z');
    announcer = new TelegramAnnouncer(repos.groups, api, () => new Date(now), 'https://app.test');
    await repos.groups.create(group());
  });

  it('should tell the chat which day opened, with the app link', async () => {
    await announcer.dayOpened('g1', 2);

    expect(api.sent).toHaveLength(1);
    expect(api.sent[0].chatId).toBe('-100');
    expect(api.sent[0].text).toContain('3');
    expect(api.sent[0].text).toContain('https://app.test');
  });

  it('should tell the chat when photos are revealed', async () => {
    await announcer.photosRevealed('g1', 0);

    expect(api.sent).toHaveLength(1);
    expect(api.sent[0].text).toContain('1');
  });

  it('should invite the old chat to the next game with its own link', async () => {
    await announcer.newGame('g1', 'Spring', 'https://api.test/j/abc');

    expect(api.sent).toHaveLength(1);
    expect(api.sent[0].text).toContain('Spring');
    expect(api.sent[0].text).toContain('https://api.test/j/abc');
  });

  it('should name neither people nor the group beyond its own chat', async () => {
    await announcer.dayOpened('g1', 0);
    await announcer.photosRevealed('g1', 0);

    for (const { text } of api.sent) {
      expect(text).not.toMatch(/Ira|Taras/);
    }
  });

  it('should write nothing when no chat is linked', async () => {
    await repos.groups.update('g1', { telegramChatId: undefined });
    await announcer.dayOpened('g1', 0);

    expect(api.sent).toEqual([]);
  });

  it('should hold night messages and send them at 08:00 in the group’s time zone', async () => {
    // 22:30 and 07:30 next morning in Kyiv (UTC+2); both wait for 08:00 Kyiv, 06:00 UTC.
    now = new Date('2026-12-03T20:30:00Z');
    await announcer.dayOpened('g1', 0);
    now = new Date('2026-12-04T05:30:00Z');
    await announcer.photosRevealed('g1', 0);
    expect(api.sent).toEqual([]);

    await announcer.flush(new Date('2026-12-04T05:59:00Z'));
    expect(api.sent).toEqual([]);

    await announcer.flush(new Date('2026-12-04T06:00:00Z'));
    expect(api.sent.map((m) => m.text)).toEqual([
      expect.stringContaining('День 1: відкрито'),
      expect.stringContaining('День 1: фото'),
    ]);
    await announcer.flush(new Date('2026-12-04T07:00:00Z'));
    expect(api.sent).toHaveLength(2);
    expect((await repos.groups.get('g1'))?.chatQueue).toBeUndefined();
  });

  it('should drop held messages when the chat was unlinked overnight', async () => {
    now = new Date('2026-12-03T20:30:00Z');
    await announcer.dayOpened('g1', 0);
    await repos.groups.update('g1', { telegramChatId: undefined });

    await announcer.flush(new Date('2026-12-04T06:00:00Z'));

    expect(api.sent).toEqual([]);
    expect((await repos.groups.get('g1'))?.chatQueue).toBeUndefined();
  });

  it('should not throw when the group is gone or the API fails', async () => {
    await expect(announcer.dayOpened('missing', 0)).resolves.toBeUndefined();
    const failing = new TelegramAnnouncer(
      repos.groups,
      { sendMessage: () => Promise.reject(new Error('down')) },
      () => new Date(now),
      'https://app.test',
    );
    await expect(failing.dayOpened('g1', 0)).resolves.toBeUndefined();
  });

  it('should follow a chat that became a supergroup and still deliver', async () => {
    api.answer = (chatId) => (chatId === '-100' ? { migratedTo: '-100777' } : 'sent');

    await announcer.dayOpened('g1', 0);

    expect(api.sent.map((m) => m.chatId)).toEqual(['-100', '-100777']);
    expect((await repos.groups.get('g1'))?.telegramChatId).toBe('-100777');
  });

  it('should unlink the chat and remember why when the bot was removed', async () => {
    api.answer = () => 'gone';

    await announcer.dayOpened('g1', 0);
    await announcer.photosRevealed('g1', 0);

    const stored = await repos.groups.get('g1');
    expect(stored?.telegramChatId).toBeUndefined();
    expect(stored?.telegramLostAt).toEqual(now);
    expect(api.sent).toHaveLength(1);
  });

  it('should unlink a lost chat while sending the held messages too', async () => {
    await repos.groups.update('g1', {
      chatQueue: { sendAt: new Date('2026-12-03T06:00:00Z'), texts: ['a', 'b'] },
    });
    api.answer = () => 'gone';

    await announcer.flush(now);

    const stored = await repos.groups.get('g1');
    expect(stored?.telegramChatId).toBeUndefined();
    expect(stored?.telegramLostAt).toEqual(now);
    expect(api.sent).toHaveLength(1);
  });

  it('should write in English for an English group', async () => {
    await repos.groups.update('g1', { settings: { ...defaultGroupSettings, language: 'en' } });

    await announcer.dayOpened('g1', 0);
    await announcer.photosRevealed('g1', 0);

    expect(api.sent[0].text).toMatch(/Day 1/);
    expect(api.sent[1].text).toMatch(/photos/i);
    for (const { text } of api.sent) {
      expect(text).not.toMatch(/[А-Яа-яІіЇїЄє]/);
    }
  });
});
