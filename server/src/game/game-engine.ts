import { nextRetentionCheck } from '../retention/retention';
import { ConflictException, ForbiddenException, Inject, Injectable, Optional } from '@nestjs/common';
import {
  Cell,
  CellState,
  CellVote,
  Group,
  GameSettings,
  Member,
  MemberSpin,
  RouletteSpin,
  SessionSubject,
} from '../data/models';
import {
  CELLS,
  CellRepository,
  GROUPS,
  GroupRepository,
  LIKES,
  LikeRepository,
  MEMBERS,
  MemberRepository,
  SUBMISSIONS,
  SubmissionRepository,
} from '../data/repositories';
import { computePoints, dayMs, totalsOf } from '../points/points-engine';
import { pointsInputOf } from '../points/points-input';
import { NOTIFICATION_SINK, NotificationSink } from '../notifications/notification-sink';
import { GroupsService } from '../groups/groups.service';
import { GameEvents } from './game-events';
import { GAME_EVENTS, RANDOM } from './game.tokens';
import { drawPairs, meetingWheel, pickPicker, spinDoors } from './roulette';
import { revealAt, surpriseMoment, voteDeadline } from './game-time';
import { Random, shuffle } from './task-picker';
import { MemberSpinView, TodayView, VoteView, dayView, spinView, taskVisibleToPlayers, voteOption } from './views';

const pickWindowMs = 3 * 60 * 60 * 1000;
const spinLeadMs = 1500;
const spinDurationMs = 5000;
const maxSpinTries = 3;
const voteOptionCount = 3;
const surpriseDoubleMs = 2 * 60 * 60 * 1000;

type TodayDayPair = NonNullable<NonNullable<TodayView['day']>['myPair']>;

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
    @Inject(SUBMISSIONS) private readonly submissions: SubmissionRepository,
    @Inject(LIKES) private readonly likes: LikeRepository,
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
      if (
        group.game.mode === 'auto' ||
        group.game.mode === 'pairs' ||
        (group.game.mode === 'surprise' && cell.dayIndex !== latest.dayIndex)
      ) {
        await this.open(group, cell, now);
      } else if (group.game.mode === 'surprise') {
        await this.advanceSurprise(group, cell, now);
      } else if (cell.dayIndex !== latest.dayIndex) {
        // A missed day: nobody can pick for it any more, so the game opens it.
        await this.performSpin(group, cell, cell.state, 'game', now);
      } else if (group.game.mode === 'vote') {
        await this.advanceVote(group, cell, now);
      } else if (cell.state === 'closed' && group.game.mode === 'meeting') {
        await this.awaitMeeting(group, cell, now);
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

  /** Meeting mode: the organizer spins the people wheel; the picked player then spins the doors. */
  async pickMember(ownerUid: string, groupId: string, now: Date): Promise<void> {
    const group = await this.groupsService.owned(ownerUid, groupId);
    await this.advance(groupId, now);
    const cells = await this.cells.list(groupId);
    const waiting = cells.find((cell) => cell.state === 'picking');
    if (group.game?.mode !== 'meeting' || !waiting || waiting.pickerMemberId) {
      throw new ConflictException('not_waiting_for_meeting');
    }
    const active = (await this.members.list(groupId)).filter((member) => member.status === 'active');
    const pickerMemberId = pickPicker(
      active.map((member) => member.id),
      cells,
      this.random,
    );
    if (!pickerMemberId) {
      throw new ConflictException('nobody_to_pick');
    }
    const candidates = meetingWheel(
      active.map((member) => member.id),
      pickerMemberId,
      this.random,
    );
    const memberSpin = {
      startAt: new Date(now.getTime() + spinLeadMs),
      durationMs: spinDurationMs,
      candidates,
      winnerIndex: candidates.indexOf(pickerMemberId),
    };
    // The spin animation runs first; the picker's window starts with it.
    const pickDeadlineAt = new Date(now.getTime() + pickWindowMs);
    if (
      // Two taps or two devices: only one wheel may name the picker.
      !(await this.cells.transition(
        group.id,
        waiting.dayIndex,
        'picking',
        { pickerMemberId, pickDeadlineAt, memberSpin },
        { absent: 'pickerMemberId' },
      ))
    ) {
      throw new ConflictException('not_waiting_for_meeting');
    }
    this.events.publish(group.id, 'roulette.member', {
      dayIndex: waiting.dayIndex,
      candidates,
      winnerIndex: memberSpin.winnerIndex,
      startAt: memberSpin.startAt.toISOString(),
      durationMs: memberSpin.durationMs,
      serverTime: now.toISOString(),
    });
    this.events.publish(group.id, 'roulette.waiting', {
      dayIndex: waiting.dayIndex,
      pickerMemberId,
      deadlineAt: pickDeadlineAt.toISOString(),
    });
    await this.notifications?.myTurn(group.id, waiting.dayIndex, pickerMemberId);
  }

  /** Vote mode: a player picks one of the three cards, or changes their card, until the deadline. */
  async vote(subject: SessionSubject, groupId: string, option: number, now: Date): Promise<void> {
    await this.groupsService.getFor(subject, groupId);
    await this.advance(groupId, now);
    const memberId = await this.memberIdOf(subject, groupId);
    if (!memberId) {
      throw new ForbiddenException('not_playing');
    }
    const voting = (await this.cells.list(groupId)).find((cell) => cell.state === 'voting');
    if (!voting?.vote) {
      throw new ConflictException('vote_closed');
    }
    if (!Number.isInteger(option) || option < 0 || option >= voting.vote.options.length) {
      throw new ConflictException('invalid_option');
    }
    if ((await this.cells.castVote(groupId, voting.dayIndex, memberId, option, now)) !== 'cast') {
      throw new ConflictException('vote_closed');
    }
    // Only the count travels: who voted for what stays with the server.
    const total = Object.keys((await this.cells.get(groupId, voting.dayIndex))?.vote?.ballots ?? {}).length;
    this.events.publish(groupId, 'vote.cast', { dayIndex: voting.dayIndex, total });
  }

  /** The organizer ends today's vote before its deadline. */
  async closeVote(ownerUid: string, groupId: string, now: Date): Promise<void> {
    const group = await this.groupsService.owned(ownerUid, groupId);
    await this.advance(groupId, now);
    const voting = (await this.cells.list(groupId)).find((cell) => cell.state === 'voting');
    if (!voting) {
      throw new ConflictException('vote_closed');
    }
    await this.finishVote(group, voting, now);
  }

  /** The "Today" screen: the current day, who has to spin and the running animation. */
  async today(
    subject: SessionSubject,
    groupId: string,
    now: Date,
    options: { asScreen?: boolean } = {},
  ): Promise<TodayView> {
    if (!options.asScreen) {
      await this.groupsService.getFor(subject, groupId);
    }
    await this.advance(groupId, now);
    const group = await this.groups.get(groupId);
    const serverTime = now.toISOString();
    const game = group?.game;
    if (!group || !game) {
      return { status: 'not_configured', serverTime };
    }
    // The big screen is a room full of players: it never sees tasks ahead.
    const isOrganizer = subject.kind === 'organizer' && !options.asScreen;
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
      ...(current.memberSpin ? { memberSpin: await this.memberSpinView(groupId, current.memberSpin) } : {}),
      ...(isOrganizer && game.mode === 'meeting' && current.state === 'picking' && !current.pickerMemberId
        ? { canStartWheel: true }
        : {}),
      ...(current.vote ? { vote: await this.voteView(groupId, current, subject) } : {}),
      ...(isOrganizer && current.state === 'voting' ? { canCloseVote: true } : {}),
      ...(current.pairs
        ? await this.myPair(groupId, current, subject).then((myPair) => (myPair ? { myPair } : {}))
        : {}),
      ...(game.mode === 'surprise'
        ? current.doubleUntil
          ? { surprise: { doubleUntil: current.doubleUntil.toISOString() } }
          : current.state === 'closed'
            ? { surprise: { waiting: true as const } }
            : {}
        : {}),
    };
    return { status: group.status === 'finished' ? 'finished' : 'active', game, day, serverTime };
  }

  private async memberSpinView(groupId: string, spin: MemberSpin): Promise<MemberSpinView> {
    const members = new Map((await this.members.list(groupId)).map((member) => [member.id, member]));
    return {
      startAt: spin.startAt.toISOString(),
      durationMs: spin.durationMs,
      winnerIndex: spin.winnerIndex,
      candidates: spin.candidates.map((memberId) => ({
        memberId,
        displayName: members.get(memberId)?.displayName ?? '—',
        ...(members.get(memberId)?.avatar ? { avatar: members.get(memberId)!.avatar } : {}),
      })),
    };
  }

  private async voteView(groupId: string, cell: Cell, subject: SessionSubject): Promise<VoteView> {
    const vote = cell.vote!;
    const cells = await this.cells.list(groupId);
    const myId = await this.memberIdOf(subject, groupId);
    const myVote = myId === undefined ? undefined : vote.ballots[myId];
    return {
      options: vote.options.map((dayIndex) => {
        const option = cells.find((item) => item.dayIndex === dayIndex)!;
        // The vote swapped today's task with the winning door's: undo that swap to show the cards as voted.
        const winnerDay = vote.winnerIndex === undefined ? undefined : vote.options[vote.winnerIndex];
        if (winnerDay === undefined || winnerDay === cell.dayIndex) {
          return voteOption(option);
        }
        if (dayIndex === winnerDay) {
          return voteOption({ ...option, task: cell.task });
        }
        if (dayIndex === cell.dayIndex) {
          return voteOption({ ...option, task: cells.find((item) => item.dayIndex === winnerDay)!.task });
        }
        return voteOption(option);
      }),
      deadlineAt: vote.deadlineAt.toISOString(),
      total: Object.keys(vote.ballots).length,
      ...(myVote !== undefined ? { myVote } : {}),
      ...(vote.winnerIndex !== undefined
        ? { winnerIndex: vote.winnerIndex, counts: await this.voteCounts(groupId, vote) }
        : {}),
    };
  }

  private async voteCounts(groupId: string, vote: CellVote): Promise<number[]> {
    const active = new Set(
      (await this.members.list(groupId)).filter((member) => member.status === 'active').map((member) => member.id),
    );
    const counts = vote.options.map(() => 0);
    for (const [memberId, option] of Object.entries(vote.ballots)) {
      if (active.has(memberId) && option >= 0 && option < counts.length) {
        counts[option]++;
      }
    }
    return counts;
  }

  /** Vote mode: the day starts voting at its open time and opens once the vote is over. */
  private async advanceVote(group: Group, cell: Cell, now: Date): Promise<void> {
    if (cell.state === 'closed') {
      const cells = await this.cells.list(group.id);
      const closed = cells.filter((item) => item.dayIndex >= cell.dayIndex && item.state === 'closed');
      const options = shuffle(closed, this.random)
        .slice(0, voteOptionCount)
        .map((item) => item.dayIndex);
      const deadlineAt = voteDeadline(cell.opensAt, group.timezone);
      const vote: CellVote = { options, deadlineAt, ballots: {} };
      if (await this.cells.transition(group.id, cell.dayIndex, 'closed', { state: 'voting', vote })) {
        this.events.publish(group.id, 'vote.started', {
          dayIndex: cell.dayIndex,
          options: options.map((day) => voteOption(closed.find((item) => item.dayIndex === day)!)),
          deadlineAt: deadlineAt.toISOString(),
        });
      }
    } else if (cell.state === 'voting' && cell.vote && cell.vote.deadlineAt.getTime() <= now.getTime()) {
      await this.finishVote(group, cell, now);
    }
  }

  /** Opens the day with the most chosen card; ties and an empty vote are settled at random. */
  private async finishVote(group: Group, cell: Cell, now: Date): Promise<void> {
    const vote = cell.vote!;
    const counts = await this.voteCounts(group.id, vote);
    const best = Math.max(...counts);
    const leaders = counts.flatMap((count, index) => (count === best ? [index] : []));
    const winnerIndex = leaders[Math.floor(this.random() * leaders.length)];
    const result = await this.cells.openBySpin(group.id, cell.dayIndex, 'voting', vote.options[winnerIndex], {
      state: 'open',
      openedAt: now,
      vote: { ...vote, winnerIndex },
    });
    if (result === 'retry') {
      // The winning door opened meanwhile; the game spins instead of leaving the day shut.
      await this.performSpin(group, cell, 'voting', 'game', now);
      return;
    }
    if (result === 'won') {
      await this.activate(group.id);
      this.events.publish(group.id, 'vote.closed', { dayIndex: cell.dayIndex, winnerIndex, counts });
      this.events.publish(group.id, 'day.opened', { dayIndex: cell.dayIndex });
      await this.notifications?.dayOpened(group.id, cell.dayIndex);
    }
  }

  /** Meeting mode: the day waits, without a picker, until the organizer starts the people wheel. */
  private async awaitMeeting(group: Group, cell: Cell, now: Date): Promise<void> {
    const pickDeadlineAt = new Date(now.getTime() + pickWindowMs);
    if (await this.cells.transition(group.id, cell.dayIndex, 'closed', { state: 'picking', pickDeadlineAt })) {
      this.events.publish(group.id, 'roulette.waiting', {
        dayIndex: cell.dayIndex,
        deadlineAt: pickDeadlineAt.toISOString(),
      });
    }
  }

  private async pairsFor(groupId: string): Promise<string[][]> {
    const [members, cells] = await Promise.all([this.members.list(groupId), this.cells.list(groupId)]);
    const active = members.filter((member) => member.status === 'active').map((member) => member.id);
    return drawPairs(
      active,
      cells.flatMap((cell) => (cell.pairs ? [cell.pairs] : [])),
      this.random,
    );
  }

  private async myPair(groupId: string, cell: Cell, subject: SessionSubject): Promise<TodayDayPair | undefined> {
    const myId = await this.memberIdOf(subject, groupId);
    const pair = myId === undefined ? undefined : cell.pairs?.find((group) => group.includes(myId));
    if (!pair) {
      return undefined;
    }
    const members = new Map((await this.members.list(groupId)).map((member) => [member.id, member]));
    return pair
      .filter((id) => id !== myId)
      .map((memberId) => ({
        memberId,
        displayName: members.get(memberId)?.displayName ?? '—',
        ...(members.get(memberId)?.avatar ? { avatar: members.get(memberId)!.avatar } : {}),
      }));
  }

  /** Surprise mode: the day waits for a hidden moment drawn when its open time comes. */
  private async advanceSurprise(group: Group, cell: Cell, now: Date): Promise<void> {
    if (!cell.surpriseAt) {
      const surpriseAt = surpriseMoment(cell.opensAt, group.timezone, this.random);
      // Two ticks may both draw; whichever write lands is the moment, nothing has opened yet.
      await this.cells.transition(group.id, cell.dayIndex, 'closed', { surpriseAt });
      if (surpriseAt.getTime() <= now.getTime()) {
        await this.open(group, { ...cell, surpriseAt }, now);
      }
    } else if (cell.surpriseAt.getTime() <= now.getTime()) {
      await this.open(group, cell, now);
    }
  }

  private async open(group: Group, cell: Cell, now: Date): Promise<void> {
    const extra = {
      ...(group.game?.mode === 'surprise' ? { doubleUntil: new Date(now.getTime() + surpriseDoubleMs) } : {}),
      ...(group.game?.mode === 'pairs' ? { pairs: await this.pairsFor(group.id) } : {}),
    };
    if (await this.cells.transition(group.id, cell.dayIndex, 'closed', { state: 'open', openedAt: now, ...extra })) {
      await this.activate(group.id);
      this.events.publish(group.id, 'day.opened', { dayIndex: cell.dayIndex });
      await this.notifications?.dayOpened(group.id, cell.dayIndex);
    }
  }

  private async startPicking(group: Group, cells: Cell[], cell: Cell, now: Date): Promise<void> {
    const members = await this.members.list(group.id);
    const active = members.filter((member) => member.status === 'active').map((member) => member.id);
    const preferred = await this.preferredPickers(group, members, cells, cell);
    const pickerMemberId = pickPicker(preferred.length > 0 ? preferred : active, cells, this.random);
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
   * Who the mode wants to pick: relay — yesterday's first finisher on time; comeback — the players with
   * the fewest points. Empty means the usual wheel among everyone.
   */
  private async preferredPickers(group: Group, members: Member[], cells: Cell[], cell: Cell): Promise<string[]> {
    const mode = group.game?.mode;
    const yesterday = cells.find((item) => item.dayIndex === cell.dayIndex - 1);
    if ((mode !== 'relay' && mode !== 'comeback') || !yesterday?.openedAt) {
      return [];
    }
    const activeIds = new Set(members.filter((member) => member.status === 'active').map((member) => member.id));
    if (mode === 'relay') {
      const dayEnds = yesterday.openedAt.getTime() + dayMs;
      const first = (await this.submissions.listDay(group.id, yesterday.dayIndex))
        .filter(
          (sub) => sub.status === 'visible' && activeIds.has(sub.memberId) && sub.submittedAt.getTime() <= dayEnds,
        )
        .sort((a, b) => a.submittedAt.getTime() - b.submittedAt.getTime())[0];
      return first ? [first.memberId] : [];
    }
    const [submissions, likes] = await Promise.all([
      this.submissions.listByGroup(group.id, cell.dayIndex),
      this.likes.listByGroup(group.id),
    ]);
    const totals = totalsOf(computePoints(pointsInputOf(members, cells, submissions, likes)));
    const points = [...activeIds].map((id) => ({ id, total: totals.get(id) ?? 0 }));
    const lowest = Math.min(...points.map((item) => item.total));
    return points.filter((item) => item.total === lowest).map((item) => item.id);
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
