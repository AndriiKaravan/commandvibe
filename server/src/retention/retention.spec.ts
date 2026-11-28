import { Group, defaultGroupSettings } from '../data/models';
import { autoDeleteAt, warningAt } from './retention';

const group = (overrides: Partial<Group> = {}): Group => ({
  id: 'g1',
  ownerUid: 'o1',
  name: 'Office',
  timezone: 'Europe/Kyiv',
  status: 'finished',
  settings: { ...defaultGroupSettings },
  game: { startDate: '2026-12-01', days: 7, openTime: '09:00', mode: 'auto', categories: ['home'] },
  inviteTokenHash: 'h',
  inviteClosed: false,
  createdAt: new Date(),
  ...overrides,
});

describe('retention dates', () => {
  it('should erase 30 days after the last game day ended, in the group time zone', () => {
    // The last day is 2026-12-07; it ends at the start of 12-08 Kyiv (UTC+2), and 30 days later is 01-07.
    expect(autoDeleteAt(group())?.toISOString()).toBe('2027-01-06T22:00:00.000Z');
  });

  it('should warn 7 and 1 days before the erase, at 10:00 local time', () => {
    expect(warningAt(group(), 7)?.toISOString()).toBe('2026-12-31T08:00:00.000Z');
    expect(warningAt(group(), 1)?.toISOString()).toBe('2027-01-06T08:00:00.000Z');
  });

  it('should have no dates for a group without a game', () => {
    expect(autoDeleteAt(group({ game: undefined }))).toBeUndefined();
  });
});
