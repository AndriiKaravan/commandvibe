import { nextRetentionCheck } from '../retention/retention';
import { ConflictException, ForbiddenException, Inject, Injectable, Optional } from '@nestjs/common';
import { Cell, CellState, Group, GameSettings, RouletteSpin, SessionSubject } from '../data/models';
import { CELLS, CellRepository, GROUPS, GroupRepository, MEMBERS, MemberRepository } from '../data/repositories';
import { NOTIFICATION_SINK, NotificationSink } from '../notifications/notification-sink';
import { GroupsService } from '../groups/groups.service';
import { GameEvents } from './game-events';
import { GAME_EVENTS, RANDOM } from './game.tokens';
import { pickPicker, spinDoors } from './roulette';
import { revealAt } from './game-time';
import { Random } from './task-picker';
import { TodayView, dayView, spinView, taskVisibleToPlayers } from './views';

const pickWindowMs = 3 * 60 * 60 * 1000;
const spinLeadMs = 1500;
const spinDurationMs = 5000;
const maxSpinTries = 3;

/**
 * Moves the game forward: opens days on schedule and runs the roulette.
 * Every step is a compare-and-set on the cell, so overlapping callers (Scheduler, readers,
 * a member's spin) can never open a day or publish an event twice.
 */
@Injectable()
export class GameEngine {
  constructor(
    private readonly groupsService: GroupsService,
    @Inject(GROUPS) private readonly groups: GroupRepository,
    @Inject(CELLS) private readonly cells: CellRepository,
    @Inject(MEMBERS) private readonly members: MemberRepository,
    @Inject(GAME_EVENTS) private readonly events: GameEvents,
    @Inject(RANDOM) private readonly random: Random,
    @Optional() @Inject(NOTIFICATION_SINK) private readonly notifications?: NotificationSink,
  ) {}

  /** Idempotent: brings the cells of one group up to [now]. */
  async advance(groupId: string, now: Date): Promise<void> {
    const group = await this.groups.get(groupId);
    if (!group?.game || group.status === 'finished') {
      return;
    }
    const cells = await this.cells.list(groupId);
    const due = cells.filter((cell) => cell.opensAt.getTime() <= now.getTime());
    const latest = due[due.length - 1];
    for (const cell of due) {
      if (cell.state === 'open') {
        continue;
      }
      if (group.game.mode === 'auto') {
        await this.open(group, cell, now);
      } else if (cell.dayIndex !== latest.dayIndex) {
        // A missed day: nobody can pick for it any more, so the game opens it.
        await this.performSpin(group, cell, cell.state, 'game', now);
      } else if (cell.state === 'closed') {
        await this.startPicking(group, cells, cell, now);
      } else if (cell.pickDeadlineAt && cell.pickDeadlineAt.getTime() <= now.getTime()) {
        await this.performSpin(group, cell, 'picking', 'game', now);
      }
    }
    await this.revealDue(group, now);
    await this.finishIfOver(group, group.game, now);
  }

  /** The chosen member spins today's roulette. */
  async spin(subject: SessionSubject, groupId: string, now: Date): Promise<void> {
    const group = await this.groupsService.getFor(subject, groupId);
    const memberId = await this.memberIdOf(subject, groupId);
    const picking = (await this.cells.list(groupId)).find((cell) => cell.state === 'picking');
    if (!picking) {
      throw new ConflictException('not_picking');
    }
    if (!memberId || picking.pickerMemberId !== memberId) {
      throw new ForbiddenException('not_your_turn');
    }
    if (picking.pickDeadlineAt && picking.pickDeadlineAt.getTime() <= now.getTime()) {
      throw new ConflictException('deadline_passed');
    }
    if (!(await this.performSpin(group, picking, 'picking', 'member', now))) {
      throw new ConflictException('not_picking');
    }
  }

  /** The "Today" screen: the current day, who has to spin and the running animation. */
  async today(subject: SessionSubject, groupId: string, now: Date): Promise<TodayView> {
    await this.groupsService.getFor(subject, groupId);
    await this.advance(groupId, now);
    const group = await this.groups.get(groupId);
    const serverTime = now.toISOString();
    const game = group?.game;
    if (!group || !game) {
      return { status: 'not_configured', serverTime };
    }
    const isOrganizer = subject.kind === 'organizer';
    const cells = await this.cells.list(groupId);
    const due = cells.filter((cell) => cell.opensAt.getTime() <= now.getTime());
    if (due.length === 0) {
      const first = cells[0];
      return {
        status: 'before_start',
        game,
        day: first && dayView(first, game, isOrganizer, group.timezone),
        serverTime,
      };
    }
    const current = due[due.length - 1];
    const day = {
      ...dayView(current, game, isOrganizer || taskVisibleToPlayers(current, now), group.timezone),
      ...(current.pickerMemberId ? { pickerMemberId: current.pickerMemberId } : {}),
      ...(current.pickDeadlineAt ? { pickDeadlineAt: current.pickDeadlineAt.toISOString() } : {}),
      ...(current.state === 'picking'
        ? { isMyTurn: current.pickerMemberId === (await this.memberIdOf(subject, groupId)) }
        : {}),
      ...(current.spin ? { spin: spinView(current.spin) } : {}),
    };
    return { status: group.status === 'finished' ? 'finished' : 'active', game, day, serverTime };
  }

  private async open(group: Group, cell: Cell, now: Date): Promise<void> {
    if (await this.cells.transition(group.id, cell.dayIndex, 'closed', { state: 'open', openedAt: now })) {
      await this.activate(group.id);
      this.events.publish(group.id, 'day.opened', { dayIndex: cell.dayIndex });
      await this.notifications?.dayOpened(group.id, cell.dayIndex);
    }
  }

  private async startPicking(group: Group, cells: Cell[], cell: Cell, now: Date): Promise<void> {
    const active = (await this.members.list(group.id)).filter((member) => member.status === 'active');
    const pickerMemberId = pickPicker(
      active.map((member) => member.id),
      cells,
      this.random,
    );
    if (!pickerMemberId) {
      await this.performSpin(group, cell, 'closed', 'game', now);
      return;
    }
    const pickDeadlineAt = new Date(now.getTime() + pickWindowMs);
    if (
      await this.cells.transition(group.id, cell.dayIndex, 'closed', {
        state: 'picking',
        pickerMemberId,
        pickDeadlineAt,
      })
    ) {
      this.events.publish(group.id, 'roulette.waiting', {
        dayIndex: cell.dayIndex,
        pickerMemberId,
        deadlineAt: pickDeadlineAt.toISOString(),
      });
      await this.notifications?.myTurn(group.id, cell.dayIndex, pickerMemberId);
    }
  }

  /**
   * Opens [cell] through the wheel. The wheel carries day numbers only; the task behind the winning
   * door becomes today's task and today's old task goes to that door, in one atomic repository step.
   * True only for the winning caller. A winning door that opened meanwhile means a fresh wheel.
   */
  private async performSpin(
    group: Group,
    cell: Cell,
    expected: CellState,
    by: RouletteSpin['by'],
    now: Date,
  ): Promise<boolean> {
    for (let attempt = 0; attempt < maxSpinTries; attempt++) {
      const cells = await this.cells.list(group.id);
      const closedDays = cells
        .filter((item) => item.dayIndex >= cell.dayIndex && item.state !== 'open')
        .map((item) => item.dayIndex);
      const { doors, winnerIndex } = spinDoors(closedDays, this.random);
      const spin: RouletteSpin = {
        startAt: new Date(now.getTime() + spinLeadMs),
        durationMs: spinDurationMs,
        doors,
        winnerIndex,
        by,
      };
      const result = await this.cells.openBySpin(group.id, cell.dayIndex, expected, doors[winnerIndex], {
        state: 'open',
        openedAt: now,
        spin,
      });
      if (result === 'retry') {
        continue;
      }
      if (result === 'lost') {
        return false;
      }
      await this.activate(group.id);
      this.events.publish(group.id, 'roulette.spin', {
        dayIndex: cell.dayIndex,
        doors,
        winnerIndex,
        startAt: spin.startAt.toISOString(),
        durationMs: spin.durationMs,
        serverTime: now.toISOString(),
        by,
      });
      this.events.publish(group.id, 'day.opened', { dayIndex: cell.dayIndex });
      await this.notifications?.dayOpened(group.id, cell.dayIndex);
      return true;
    }
    return false;
  }

  /** A started draft leaves the draft retention behind; its game sets a new one when it ends. */
  private async activate(groupId: string): Promise<void> {
    if (await this.groups.setStatus(groupId, 'draft', 'active')) {
      await this.groups.update(groupId, { retention: undefined, retentionCheckAt: undefined });
    }
  }

  /** Announces each open day whose photos became visible; access itself follows the clock, not this step. */
  private async revealDue(group: Group, now: Date): Promise<void> {
    for (const cell of await this.cells.list(group.id)) {
      if (
        cell.state !== 'open' ||
        cell.revealedAt ||
        revealAt(cell.opensAt, group.timezone).getTime() > now.getTime()
      ) {
        continue;
      }
      if (await this.cells.markRevealed(group.id, cell.dayIndex, now)) {
        this.events.publish(group.id, 'photos.revealed', { dayIndex: cell.dayIndex });
        await this.notifications?.photosRevealed(group.id, cell.dayIndex);
      }
    }
  }

  /** The game ends once the last day's photos are revealed; late submissions are possible until then. */
  private async finishIfOver(group: Group, game: GameSettings, now: Date): Promise<void> {
    const last = await this.cells.get(group.id, game.days - 1);
    if (last?.state !== 'open' || now.getTime() < revealAt(last.opensAt, group.timezone).getTime()) {
      return;
    }
    if (await this.groups.setStatus(group.id, 'active', 'finished')) {
      const finished: Group = { ...group, status: 'finished', retention: undefined };
      await this.groups.update(group.id, { retentionCheckAt: nextRetentionCheck(finished) });
      this.events.publish(group.id, 'game.finished', {});
    }
  }

  /** The member record that plays for this session: a member, or an organizer who plays too. */
  private async memberIdOf(subject: SessionSubject, groupId: string): Promise<string | undefined> {
    if (subject.kind === 'member') {
      return subject.id;
    }
    const members = await this.members.list(groupId);
    return members.find((member) => member.organizerUid === subject.id && member.status === 'active')?.id;
  }
}
