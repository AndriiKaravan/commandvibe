import { ConflictException, ForbiddenException } from '@nestjs/common';
import { GameMode, SessionSubject } from '../data/models';
import { aSubmission } from '../data/repositories.contract';
import { createMemoryRepositories } from '../data/memory/memory-repositories';
import { GroupsService } from '../groups/groups.service';
import { CalendarService } from './calendar.service';
import { GameEngine } from './game-engine';
import { GameEvents } from './game-events';

function seeded(seed: number): () => number {
  let state = seed;
  return () => {
    state = (state * 1664525 + 1013904223) % 4294967296;
    return state / 4294967296;
  };
}

class RecordingEvents implements GameEvents {
  readonly log: { groupId: string; event: string; payload: Record<string, unknown> }[] = [];

  publish(groupId: string, event: string, payload: Record<string, unknown>): void {
    this.log.push({ groupId, event, payload });
  }

  of(event: string): Record<string, unknown>[] {
    return this.log.filter((entry) => entry.event === event).map((entry) => entry.payload);
  }

  names(): string[] {
    return this.log.map((entry) => entry.event);
  }
}

const at = (iso: string) => new Date(iso);
const organizer = { uid: 'org-1', email: 'olena@example.com', displayName: 'Olena', createdAt: new Date() };
const ownerSubject: SessionSubject = { kind: 'organizer', id: 'org-1' };

describe('GameEngine', () => {
  let repos: ReturnType<typeof createMemoryRepositories>;
  let groupsService: GroupsService;
  let calendar: CalendarService;
  let engine: GameEngine;
  let events: RecordingEvents;
  let groupId: string;
  let now: Date;

  beforeEach(async () => {
    now = at('2026-11-28T10:00:00Z');
    repos = createMemoryRepositories();
    events = new RecordingEvents();
    await repos.organizers.upsert(organizer);
    groupsService = new GroupsService(repos.groups, repos.members, repos.organizers, () => now, 'https://app.test');
    engine = new GameEngine(
      groupsService,
      repos.groups,
      repos.cells,
      repos.members,
      events,
      seeded(3),
      repos.submissions,
      repos.likes,
    );
    calendar = new CalendarService(groupsService, repos.groups, repos.cells, () => now, seeded(1), engine);
    groupId = (await groupsService.create('org-1', { name: 'Office', timezone: 'Europe/Kyiv', playsToo: false })).group
      .id;
  });

  const setup = (mode: GameMode, days = 7, startDate = '2026-12-01') =>
    calendar.configure('org-1', groupId, { startDate, days, mode, categories: ['home'] });

  async function addMember(id: string, status: 'active' | 'pending' | 'removed' = 'active'): Promise<SessionSubject> {
    await repos.members.createUnique({
      id,
      groupId,
      displayName: id,
      nameKey: id,
      status,
      isOrganizer: false,
      createdAt: now,
    });
    return { kind: 'member', id, groupId };
  }

  const stateOf = async (day: number) => (await repos.cells.get(groupId, day))?.state;

  describe('auto mode', () => {
    it('should open day 0 at openTime in the group zone, once, and activate the group', async () => {
      await setup('auto');
      await engine.advance(groupId, at('2026-12-01T06:59:00Z'));
      expect(events.names()).toEqual([]);
      expect(await stateOf(0)).toBe('closed');

      const opensAt = at('2026-12-01T07:00:00Z');
      await engine.advance(groupId, opensAt);
      expect(events.of('day.opened')).toEqual([{ dayIndex: 0 }]);
      expect((await repos.cells.get(groupId, 0))?.openedAt).toEqual(opensAt);
      expect((await repos.groups.get(groupId))?.status).toBe('active');

      await engine.advance(groupId, at('2026-12-01T07:05:00Z'));
      expect(events.of('day.opened')).toHaveLength(1);
    });

    it('should publish one event when three advances run in parallel', async () => {
      await setup('auto');
      const when = at('2026-12-01T07:00:00Z');
      await Promise.all([engine.advance(groupId, when), engine.advance(groupId, when), engine.advance(groupId, when)]);
      expect(events.of('day.opened')).toEqual([{ dayIndex: 0 }]);
    });

    it('should open day 0 at once when the game starts today after openTime', async () => {
      now = at('2026-11-28T07:30:00Z');
      await setup('auto', 7, '2026-11-28');
      await engine.advance(groupId, now);
      expect(events.of('day.opened')).toEqual([{ dayIndex: 0 }]);
      expect(await stateOf(1)).toBe('closed');
    });

    it('should open every missed day in order after a gap without ticks', async () => {
      await setup('auto');
      await engine.advance(groupId, at('2026-12-03T08:00:00Z'));
      expect(events.of('day.opened')).toEqual([{ dayIndex: 0 }, { dayIndex: 1 }, { dayIndex: 2 }]);
      expect(await stateOf(3)).toBe('closed');
    });

    it('should do nothing before the game is configured', async () => {
      await engine.advance(groupId, at('2026-12-01T07:00:00Z'));
      expect(events.names()).toEqual([]);
    });
  });

  describe('surprise mode', () => {
    // openTime 09:00 Kyiv = 07:00Z; the hidden moment falls before 18:00 Kyiv = 16:00Z.
    const day0 = at('2026-12-01T07:00:00Z');

    it('should open the day once at a hidden moment before 18:00 with two hours of double points', async () => {
      await setup('surprise');
      await addMember('m1');
      await engine.advance(groupId, day0);
      const waiting = await repos.cells.get(groupId, 0);
      expect(waiting?.state).toBe('closed');
      const surpriseAt = waiting!.surpriseAt!;
      expect(surpriseAt.getTime()).toBeGreaterThanOrEqual(day0.getTime());
      expect(surpriseAt.getTime()).toBeLessThan(at('2026-12-01T16:00:00Z').getTime());
      const today = await engine.today({ kind: 'member', id: 'm1', groupId }, groupId, day0);
      expect(today.day?.surprise).toEqual({ waiting: true });
      expect(JSON.stringify(today)).not.toContain(surpriseAt.toISOString());

      await engine.advance(groupId, new Date(surpriseAt.getTime() - 1));
      expect(await stateOf(0)).toBe('closed');
      await Promise.all([engine.advance(groupId, surpriseAt), engine.advance(groupId, surpriseAt)]);
      const opened = await repos.cells.get(groupId, 0);
      expect(opened?.state).toBe('open');
      expect(opened?.doubleUntil).toEqual(new Date(surpriseAt.getTime() + 2 * 60 * 60 * 1000));
      expect(events.of('day.opened')).toHaveLength(1);
      const after = await engine.today({ kind: 'member', id: 'm1', groupId }, groupId, surpriseAt);
      expect(after.day?.surprise).toEqual({ doubleUntil: opened!.doubleUntil!.toISOString() });
    });

    it('should open a missed surprise day at once when the next day comes', async () => {
      await setup('surprise');
      await engine.advance(groupId, at('2026-12-02T07:00:00Z'));
      expect(await stateOf(0)).toBe('open');
    });
  });

  describe('pairs mode', () => {
    const day0 = at('2026-12-01T07:00:00Z');

    it('should open the day with everyone paired and show each player their partner', async () => {
      await setup('pairs');
      for (const id of ['m1', 'm2', 'm3', 'm4']) {
        await addMember(id);
      }
      await addMember('m5', 'pending');
      await Promise.all([engine.advance(groupId, day0), engine.advance(groupId, day0)]);
      const cell = await repos.cells.get(groupId, 0);
      expect(cell?.state).toBe('open');
      expect(cell?.pairs?.flat().sort()).toEqual(['m1', 'm2', 'm3', 'm4']);
      expect(events.of('day.opened')).toHaveLength(1);

      const partnerOfM1 = cell!.pairs!.find((pair) => pair.includes('m1'))!.filter((id) => id !== 'm1');
      const today = await engine.today({ kind: 'member', id: 'm1', groupId }, groupId, day0);
      expect(today.day?.myPair?.map((partner) => partner.memberId)).toEqual(partnerOfM1);
      expect(today.day?.myPair?.[0]).toMatchObject({ displayName: partnerOfM1[0] });
      const late = await addMember('m6');
      expect((await engine.today(late, groupId, day0)).day?.myPair).toBeUndefined();
    });
  });

  describe('vote mode', () => {
    // openTime 09:00 Kyiv (UTC+2): the vote runs until 10:00, at least an hour.
    const day0 = at('2026-12-01T07:00:00Z');
    const deadline = at('2026-12-01T08:00:00Z');

    async function voting() {
      await setup('vote');
      const players = [await addMember('m1'), await addMember('m2'), await addMember('m3')];
      await engine.advance(groupId, day0);
      return players;
    }

    it('should open a vote on three closed days, showing categories and never the task', async () => {
      await voting();
      const cell = await repos.cells.get(groupId, 0);
      expect(cell?.state).toBe('voting');
      expect(cell?.vote?.options).toHaveLength(3);
      expect(cell?.vote?.deadlineAt).toEqual(deadline);
      const [started] = events.of('vote.started') as { options: { dayIndex: number; categories: string[] }[] }[];
      expect(started.options.map((option) => option.dayIndex)).toEqual(cell?.vote?.options);
      expect(JSON.stringify(started)).not.toContain('title');
      const today = await engine.today({ kind: 'member', id: 'm1', groupId }, groupId, day0);
      expect(today.day?.task).toBeUndefined();
      expect(today.day?.vote).toMatchObject({ deadlineAt: deadline.toISOString(), total: 0 });
    });

    it('should open the day with the card most players chose, once, and move its task to today', async () => {
      const [m1, m2, m3] = await voting();
      const options = (await repos.cells.get(groupId, 0))!.vote!.options;
      const chosenTask = (await repos.cells.get(groupId, options[2]))!.task;
      await engine.vote(m1, groupId, 2, day0);
      await engine.vote(m2, groupId, 2, day0);
      await engine.vote(m3, groupId, 0, day0);
      const mine = await engine.today(m3, groupId, day0);
      expect(mine.day?.vote).toMatchObject({ myVote: 0, total: 3 });

      await Promise.all([engine.advance(groupId, deadline), engine.advance(groupId, deadline)]);
      const cell = await repos.cells.get(groupId, 0);
      expect(cell?.state).toBe('open');
      expect(cell?.task).toEqual(chosenTask);
      expect(cell?.vote?.winnerIndex).toBe(2);
      expect(events.of('vote.closed')).toEqual([{ dayIndex: 0, winnerIndex: 2, counts: [1, 0, 2] }]);
      expect(events.of('day.opened')).toHaveLength(1);
      // The cards look after the vote as they did during it.
      const during = events.of('vote.started')[0].options;
      const after = await engine.today(m1, groupId, deadline);
      expect(after.day?.vote?.options).toEqual(during);
      expect(after.day?.vote).toMatchObject({ winnerIndex: 2, counts: [1, 0, 2] });
      await expect(engine.vote(m1, groupId, 1, deadline)).rejects.toThrow(new ConflictException('vote_closed'));
    });

    it('should ignore the ballots of removed members and pick among the options when nobody voted', async () => {
      const [m1] = await voting();
      await engine.vote(m1, groupId, 1, day0);
      await repos.members.update(groupId, 'm1', { status: 'removed' });
      await engine.advance(groupId, deadline);
      expect(events.of('vote.closed')[0]).toMatchObject({ counts: [0, 0, 0] });
      expect([0, 1, 2]).toContain((await repos.cells.get(groupId, 0))?.vote?.winnerIndex);
    });

    it('should refuse a card that does not exist and let the organizer close the vote early', async () => {
      const [m1] = await voting();
      await expect(engine.vote(m1, groupId, 3, day0)).rejects.toThrow(new ConflictException('invalid_option'));
      expect((await engine.today(ownerSubject, groupId, day0)).day?.canCloseVote).toBe(true);
      expect((await engine.today(m1, groupId, day0)).day?.canCloseVote).toBeUndefined();
      await engine.closeVote('org-1', groupId, day0);
      expect(await stateOf(0)).toBe('open');
    });
  });

  describe('relay and comeback', () => {
    const day0 = at('2026-12-01T07:00:00Z');
    const day1 = at('2026-12-02T07:00:00Z');

    /** Day 0 opens by the game once its pick window ran out. */
    async function openDayZero(mode: GameMode) {
      await setup(mode);
      for (const id of ['m1', 'm2', 'm3']) {
        await addMember(id);
      }
      await engine.advance(groupId, day0);
      await engine.advance(groupId, at('2026-12-01T10:00:00Z'));
      expect(await stateOf(0)).toBe('open');
    }

    const photo = (memberId: string, iso: string, status: 'visible' | 'hidden' = 'visible') =>
      repos.submissions.put(
        { ...aSubmission(groupId, 0, memberId), submittedAt: at(iso), updatedAt: at(iso), status },
        null,
      );

    it('should hand the relay to whoever first did yesterday, a hidden photo not counting', async () => {
      await openDayZero('relay');
      await photo('m3', '2026-12-01T10:05:00Z', 'hidden');
      await photo('m1', '2026-12-01T11:00:00Z');
      await photo('m2', '2026-12-01T10:30:00Z');
      await engine.advance(groupId, day1);
      expect((await repos.cells.get(groupId, 1))?.pickerMemberId).toBe('m2');
    });

    it('should fall back to the usual wheel when nobody did yesterday on time', async () => {
      await openDayZero('relay');
      await photo('m1', '2026-12-02T12:00:00Z');
      await engine.advance(groupId, day1);
      const cell = await repos.cells.get(groupId, 1);
      expect(cell?.state).toBe('picking');
      expect(['m1', 'm2', 'm3']).toContain(cell?.pickerMemberId);
    });

    it('should give the comeback pick to the player with the fewest points', async () => {
      await openDayZero('comeback');
      await photo('m1', '2026-12-01T10:10:00Z');
      await photo('m2', '2026-12-01T10:20:00Z');
      await engine.advance(groupId, day1);
      expect((await repos.cells.get(groupId, 1))?.pickerMemberId).toBe('m3');
    });
  });

  describe('roulette mode', () => {
    const opening = at('2026-12-01T07:00:00Z');

    it('should hand the day to an active member with three hours to spin', async () => {
      await setup('roulette');
      await addMember('m1');
      await addMember('m2');
      await addMember('m3', 'pending');
      await addMember('m4', 'removed');
      await engine.advance(groupId, opening);

      const cell = await repos.cells.get(groupId, 0);
      expect(cell?.state).toBe('picking');
      expect(['m1', 'm2']).toContain(cell?.pickerMemberId);
      expect(events.of('roulette.waiting')).toEqual([
        { dayIndex: 0, pickerMemberId: cell?.pickerMemberId, deadlineAt: '2026-12-01T10:00:00.000Z' },
      ]);
      await engine.advance(groupId, at('2026-12-01T07:01:00Z'));
      expect(events.of('roulette.waiting')).toHaveLength(1);
    });

    it('should let only the chosen member spin, with a synchronized wheel of day numbers', async () => {
      await setup('roulette');
      const m1 = await addMember('m1');
      const m2 = await addMember('m2');
      await engine.advance(groupId, opening);
      const before = (await calendar.calendar(ownerSubject, groupId)).days.map((day) => day.task?.id);
      const picker = (await repos.cells.get(groupId, 0))?.pickerMemberId;
      const [chosen, other] = picker === 'm1' ? [m1, m2] : [m2, m1];

      const spinTime = at('2026-12-01T07:00:30Z');
      await expect(engine.spin(other, groupId, spinTime)).rejects.toThrow(new ForbiddenException('not_your_turn'));
      await engine.spin(chosen, groupId, spinTime);

      const [spin] = events.of('roulette.spin') as {
        dayIndex: number;
        doors: number[];
        winnerIndex: number;
        startAt: string;
        durationMs: number;
        serverTime: string;
        by: string;
      }[];
      expect(spin).toMatchObject({
        dayIndex: 0,
        durationMs: 5000,
        by: 'member',
        startAt: '2026-12-01T07:00:31.500Z',
        serverTime: spinTime.toISOString(),
      });
      expect([...spin.doors].sort((a, b) => a - b)).toEqual([0, 1, 2, 3, 4, 5, 6]);
      expect(events.names()).toEqual(['roulette.waiting', 'roulette.spin', 'day.opened']);
      expect(await stateOf(0)).toBe('open');

      const winnerDay = spin.doors[spin.winnerIndex];
      const after = (await calendar.calendar(ownerSubject, groupId)).days.map((day) => day.task?.id);
      expect(after[0]).toBe(before[winnerDay]);
      expect(after[winnerDay]).toBe(before[0]);
    });

    it('should refuse a spin when nothing is being picked', async () => {
      await setup('roulette');
      const m1 = await addMember('m1');
      await expect(engine.spin(m1, groupId, at('2026-12-01T06:00:00Z'))).rejects.toThrow(
        new ConflictException('not_picking'),
      );
    });

    it('should refuse a spin at the deadline and let the game spin instead', async () => {
      await setup('roulette');
      const m1 = await addMember('m1');
      await engine.advance(groupId, opening);
      const deadline = at('2026-12-01T10:00:00Z');
      await expect(engine.spin(m1, groupId, deadline)).rejects.toThrow(new ConflictException('deadline_passed'));
      expect(await stateOf(0)).toBe('picking');

      await engine.advance(groupId, at('2026-12-01T09:59:59Z'));
      expect(await stateOf(0)).toBe('picking');
      await engine.advance(groupId, deadline);
      expect(await stateOf(0)).toBe('open');
      expect((await repos.cells.get(groupId, 0))?.spin?.by).toBe('game');
      expect(events.of('roulette.spin')).toHaveLength(1);
    });

    it('should produce a single spin when a member and the game race at the deadline', async () => {
      await setup('roulette');
      const m1 = await addMember('m1');
      await engine.advance(groupId, opening);
      const results = await Promise.allSettled([
        engine.spin(m1, groupId, at('2026-12-01T09:59:59Z')),
        engine.advance(groupId, at('2026-12-01T10:00:00Z')),
      ]);
      expect(results.some((result) => result.status === 'fulfilled')).toBe(true);
      expect(events.of('roulette.spin')).toHaveLength(1);
      expect(events.of('day.opened')).toHaveLength(1);
      expect(await stateOf(0)).toBe('open');
    });

    it('should spin at once by the game when nobody can play', async () => {
      await setup('roulette');
      await engine.advance(groupId, opening);
      expect(events.names()).toEqual(['roulette.spin', 'day.opened']);
      expect((await repos.cells.get(groupId, 0))?.spin?.by).toBe('game');
    });

    it('should keep every task exactly once when parallel advances catch up on missed days', async () => {
      await setup('roulette');
      await addMember('m1');
      await addMember('m2');
      const taskIds = async () =>
        (await repos.cells.list(groupId)).map((cell) => (cell.task.kind === 'catalog' ? cell.task.taskId : '')).sort();
      const before = await taskIds();
      const later = at('2026-12-05T08:00:00Z');
      await Promise.all([
        engine.advance(groupId, later),
        engine.advance(groupId, later),
        engine.advance(groupId, later),
      ]);
      expect(await taskIds()).toEqual(before);
      expect(events.of('day.opened').map((opened) => opened.dayIndex)).toEqual([0, 1, 2, 3]);
    });

    it('should let an organizer who plays spin', async () => {
      const ownGroup = (await groupsService.create('org-1', { name: 'Own', timezone: 'Europe/Kyiv' })).group.id;
      await calendar.configure('org-1', ownGroup, {
        startDate: '2026-12-01',
        days: 7,
        mode: 'roulette',
        categories: ['home'],
      });
      await engine.advance(ownGroup, opening);
      expect((await repos.cells.get(ownGroup, 0))?.state).toBe('picking');
      await engine.spin(ownerSubject, ownGroup, at('2026-12-01T07:00:30Z'));
      expect((await repos.cells.get(ownGroup, 0))?.state).toBe('open');
    });

    it('should open older days by the game and give the roulette only to the latest one', async () => {
      await setup('roulette');
      await addMember('m1');
      await engine.advance(groupId, at('2026-12-03T08:00:00Z'));
      expect(events.of('roulette.spin').map((spin) => spin.dayIndex)).toEqual([0, 1]);
      expect(await stateOf(2)).toBe('picking');
      expect(events.of('roulette.waiting').map((waiting) => waiting.dayIndex)).toEqual([2]);
    });
  });

  describe('revealing photos', () => {
    it('should announce a day once, at 9:00 two days after it opened', async () => {
      await setup('auto');
      await engine.advance(groupId, at('2026-12-01T07:00:00Z'));
      await engine.advance(groupId, at('2026-12-03T06:59:00Z'));
      expect(events.of('photos.revealed')).toEqual([]);
      await engine.advance(groupId, at('2026-12-03T07:00:00Z'));
      expect(events.of('photos.revealed')).toEqual([{ dayIndex: 0 }]);
      await engine.advance(groupId, at('2026-12-03T07:05:00Z'));
      expect(events.of('photos.revealed')).toHaveLength(1);
      expect((await repos.cells.get(groupId, 0))?.revealedAt).toEqual(at('2026-12-03T07:00:00Z'));
    });

    it('should announce once when two callers advance at the same moment', async () => {
      await setup('auto');
      const moment = at('2026-12-03T07:00:00Z');
      await Promise.all([engine.advance(groupId, moment), engine.advance(groupId, moment)]);
      expect(events.of('photos.revealed').filter((p) => p.dayIndex === 0)).toHaveLength(1);
    });

    it('should reveal every missed day exactly once, in order, after a long silence', async () => {
      await setup('auto');
      await engine.advance(groupId, at('2026-12-05T07:00:00Z'));
      expect(events.of('photos.revealed')).toEqual([{ dayIndex: 0 }, { dayIndex: 1 }, { dayIndex: 2 }]);
      await engine.advance(groupId, at('2026-12-05T07:01:00Z'));
      expect(events.of('photos.revealed')).toHaveLength(3);
    });

    it('should not reveal a day that is not open yet', async () => {
      await setup('roulette');
      await addMember('m1');
      await engine.advance(groupId, at('2026-12-01T07:00:00Z'));
      expect(events.of('photos.revealed')).toEqual([]);
    });

    it('should follow the scheduled date, so a day opened late still reveals on time', async () => {
      await setup('roulette');
      await addMember('m1');
      await engine.advance(groupId, at('2026-12-01T07:00:00Z'));
      await engine.advance(groupId, at('2026-12-01T11:00:00Z'));
      expect((await repos.cells.get(groupId, 0))?.state).toBe('open');
      await engine.advance(groupId, at('2026-12-03T07:00:00Z'));
      expect(events.of('photos.revealed').filter((p) => p.dayIndex === 0)).toHaveLength(1);
    });
  });

  describe('what players must not learn early', () => {
    it('should keep task details out of every event', async () => {
      await setup('roulette');
      const m1 = await addMember('m1');
      await engine.advance(groupId, at('2026-12-01T07:00:00Z'));
      await engine.spin(m1, groupId, at('2026-12-01T07:00:30Z'));
      expect(JSON.stringify(events.log)).not.toMatch(/taskId|title|description|"task"/);
    });

    it('should show the task only after the animation has ended', async () => {
      await setup('roulette');
      const m1 = await addMember('m1');
      await engine.advance(groupId, at('2026-12-01T07:00:00Z'));
      const picking = await engine.today(m1, groupId, at('2026-12-01T07:00:10Z'));
      expect(picking.day).toMatchObject({ state: 'picking', pickerMemberId: 'm1' });
      expect(picking.day).not.toHaveProperty('task');

      await engine.spin(m1, groupId, at('2026-12-01T07:00:30Z'));
      const spinning = await engine.today(m1, groupId, at('2026-12-01T07:00:35Z'));
      expect(spinning.day).toMatchObject({ state: 'open', spin: { by: 'member', durationMs: 5000 } });
      expect(spinning.day).not.toHaveProperty('task');
      expect(await calendar.calendar(m1, groupId)).toBeDefined();

      const done = await engine.today(m1, groupId, at('2026-12-01T07:00:36.500Z'));
      expect(done.day?.task).toBeDefined();
    });
  });

  describe('whose turn it is', () => {
    it('should tell only the chosen member that it is their turn', async () => {
      await setup('roulette');
      const m1 = await addMember('m1');
      const m2 = await addMember('m2');
      await engine.advance(groupId, at('2026-12-01T07:00:00Z'));
      const picker = (await repos.cells.get(groupId, 0))?.pickerMemberId;
      const [mine, theirs] = picker === 'm1' ? [m1, m2] : [m2, m1];
      const when = at('2026-12-01T07:00:10Z');
      expect((await engine.today(mine, groupId, when)).day).toMatchObject({ pickerMemberId: picker, isMyTurn: true });
      expect((await engine.today(theirs, groupId, when)).day).toMatchObject({
        pickerMemberId: picker,
        isMyTurn: false,
      });
    });

    it('should not claim a turn for the organizer who does not play', async () => {
      await setup('roulette');
      await addMember('m1');
      await engine.advance(groupId, at('2026-12-01T07:00:00Z'));
      const view = await engine.today(ownerSubject, groupId, at('2026-12-01T07:00:10Z'));
      expect(view.day).toMatchObject({ isMyTurn: false });
    });

    it('should leave isMyTurn out once the day is open', async () => {
      await setup('auto');
      const m1 = await addMember('m1');
      const view = await engine.today(m1, groupId, at('2026-12-01T07:00:10Z'));
      expect(view.day).not.toHaveProperty('isMyTurn');
    });
  });

  describe('today', () => {
    it('should report each stage of the game', async () => {
      const m1 = await addMember('m1');
      expect((await engine.today(m1, groupId, at('2026-12-01T07:00:00Z'))).status).toBe('not_configured');

      await setup('auto');
      const before = await engine.today(m1, groupId, at('2026-12-01T06:00:00Z'));
      expect(before).toMatchObject({ status: 'before_start', day: { dayIndex: 0, state: 'closed' } });
      expect(before.day).not.toHaveProperty('task');

      const active = await engine.today(m1, groupId, at('2026-12-02T08:00:00Z'));
      expect(active).toMatchObject({ status: 'active', day: { dayIndex: 1, state: 'open' } });
      expect(active.day?.task).toBeDefined();
      expect(active.serverTime).toBe('2026-12-02T08:00:00.000Z');
    });

    it('should finish only after the last day was revealed and say so once', async () => {
      await setup('auto');
      const m1 = await addMember('m1');
      // The last day (6) opens on 2026-12-07 and its photos are revealed on 2026-12-09 at 9:00 Kyiv.
      await engine.advance(groupId, at('2026-12-09T06:59:00Z'));
      expect(events.of('game.finished')).toHaveLength(0);
      expect((await repos.groups.get(groupId))?.status).toBe('active');
      const end = at('2026-12-09T07:00:00Z');
      await Promise.all([engine.advance(groupId, end), engine.advance(groupId, end), engine.advance(groupId, end)]);
      expect(events.of('game.finished')).toHaveLength(1);
      expect((await repos.groups.get(groupId))?.status).toBe('finished');
      // The game was 7 days from 12-01, so the first retention warning is due 12-31 at 10:00 Kyiv.
      expect((await repos.groups.get(groupId))?.retentionCheckAt?.toISOString()).toBe('2026-12-31T08:00:00.000Z');
      expect((await engine.today(m1, groupId, end)).status).toBe('finished');
      await engine.advance(groupId, at('2026-12-10T07:00:00Z'));
      expect(events.of('game.finished')).toHaveLength(1);
    });

    it('should refuse someone outside the group', async () => {
      await setup('auto');
      await expect(
        engine.today({ kind: 'member', id: 'x', groupId: 'other' }, groupId, at('2026-12-01T07:00:00Z')),
      ).rejects.toBeInstanceOf(ForbiddenException);
    });
  });
});
