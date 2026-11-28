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

  it('should stay silent at night in the group’s time zone', async () => {
    now = new Date('2026-12-03T20:30:00Z');
    await announcer.dayOpened('g1', 0);
    now = new Date('2026-12-03T05:30:00Z');
    await announcer.photosRevealed('g1', 0);

    expect(api.sent).toEqual([]);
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
});
