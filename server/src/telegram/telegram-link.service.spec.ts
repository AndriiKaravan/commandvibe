import { createMemoryRepositories } from '../data/memory/memory-repositories';
import { Group, defaultGroupSettings } from '../data/models';
import { GroupsService } from '../groups/groups.service';
import { TelegramLinkService } from './telegram-link.service';

describe('TelegramLinkService', () => {
  let repos: ReturnType<typeof createMemoryRepositories>;
  let service: TelegramLinkService;
  let now: number;

  const group = (): Group => ({
    id: 'g1',
    ownerUid: 'u1',
    name: 'Office',
    timezone: 'Europe/Kyiv',
    status: 'active',
    settings: { ...defaultGroupSettings },
    inviteTokenHash: 'h',
    inviteClosed: false,
    createdAt: new Date(),
  });

  beforeEach(async () => {
    now = Date.UTC(2026, 11, 3, 9);
    repos = createMemoryRepositories();
    await repos.groups.create(group());
    const groups = { owned: async () => group() } as unknown as GroupsService;
    service = new TelegramLinkService(groups, repos.groups, () => new Date(now));
  });

  it('should link with a fresh code and keep no secret afterwards', async () => {
    const { code } = await service.issueCode('u1', 'g1');

    expect(await service.connect(code, '-100')).toBe(true);
    const stored = await repos.groups.get('g1');
    expect(stored?.telegramChatId).toBe('-100');
    expect(stored?.telegramLink).toBeUndefined();
  });

  it('should refuse the same code a second time', async () => {
    const { code } = await service.issueCode('u1', 'g1');
    await service.connect(code, '-100');

    expect(await service.connect(code, '-200')).toBe(false);
  });

  it('should refuse a code after 15 minutes but accept it just before', async () => {
    const { code } = await service.issueCode('u1', 'g1');
    now += 14 * 60_000;
    expect(await service.connect(code, '-100')).toBe(true);

    await service.unlink('u1', 'g1');
    const second = await service.issueCode('u1', 'g1');
    now += 16 * 60_000;
    expect(await service.connect(second.code, '-100')).toBe(false);
  });

  it('should make an earlier unused code stop working when a new one is issued', async () => {
    const first = await service.issueCode('u1', 'g1');
    const second = await service.issueCode('u1', 'g1');

    expect(await service.connect(first.code, '-100')).toBe(false);
    expect(await service.connect(second.code, '-100')).toBe(true);
  });

  it('should keep codes of the wrong shape or for unknown groups out', async () => {
    expect(await service.connect('', '-1')).toBe(false);
    expect(await service.connect('no-dash-here-at-all!!', '-1')).toBe(false);
    expect(await service.connect('unknowngroup-abcdefgh', '-1')).toBe(false);
  });
});
