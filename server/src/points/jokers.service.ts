import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  Inject,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { ledgerOf } from '../data/jokers';
import { Cell, SessionSubject } from '../data/models';
import {
  CELLS,
  CellRepository,
  MEMBERS,
  MemberRepository,
  SUBMISSIONS,
  SubmissionRepository,
} from '../data/repositories';
import { GameEvents } from '../game/game-events';
import { GameEngine } from '../game/game-engine';
import { GAME_EVENTS } from '../game/game.tokens';
import { GroupsService } from '../groups/groups.service';
import { PhotosService } from '../photos/photos.service';
import { earnedJokers, jokerStreakLength } from './joker-earnings';

export type JokerKind = 'skip' | 'double' | 'gift';

export interface JokersView {
  available: number;
  /** Days done in a row still needed for the next joker. */
  nextIn: number;
  streakLength: number;
  used: { dayIndex: number; kind: 'skip' | 'double' }[];
  /** The open day a joker can be spent on, absent when none is open. */
  today?: { dayIndex: number; done: boolean; used?: 'skip' | 'double' };
}

/** Jokers for streaks (design 9): skip a day, double a day, or pass one to someone else. */
@Injectable()
export class JokersService {
  constructor(
    private readonly groups: GroupsService,
    private readonly photos: PhotosService,
    private readonly engine: GameEngine,
    @Inject(MEMBERS) private readonly members: MemberRepository,
    @Inject(CELLS) private readonly cells: CellRepository,
    @Inject(SUBMISSIONS) private readonly submissions: SubmissionRepository,
    @Inject(GAME_EVENTS) private readonly events: GameEvents,
  ) {}

  async view(subject: SessionSubject, groupId: string, now: Date): Promise<JokersView> {
    const memberId = await this.playerOf(subject, groupId, now);
    return this.viewOf(groupId, memberId, now);
  }

  async use(subject: SessionSubject, groupId: string, body: unknown, now: Date): Promise<JokersView> {
    const { kind, to } = parseUse(body);
    const memberId = await this.playerOf(subject, groupId, now);
    const { earned, cells } = await this.earningsOf(groupId, memberId, now);
    if (kind === 'gift') {
      if (to === memberId) {
        throw new BadRequestException('gift_to_self');
      }
      if ((await this.members.get(groupId, to!))?.status !== 'active') {
        throw new NotFoundException('member_not_found');
      }
      if ((await this.members.giftJoker(groupId, memberId, to!, earned)) === 'none') {
        throw new ConflictException('no_joker');
      }
    } else {
      const today = currentDay(cells, now);
      if (!today) {
        throw new ConflictException('no_open_day');
      }
      if (kind === 'skip' && (await this.submissions.get(groupId, today.dayIndex, memberId))) {
        throw new ConflictException('already_done');
      }
      const result = await this.members.spendJoker(groupId, memberId, earned, { dayIndex: today.dayIndex, kind });
      if (result !== 'spent') {
        throw new ConflictException(result === 'day_used' ? 'joker_used_today' : 'no_joker');
      }
    }
    // Points and the rating change; clients reload them on this event.
    this.events.publish(groupId, 'joker.used', { kind });
    return this.viewOf(groupId, memberId, now);
  }

  private async viewOf(groupId: string, memberId: string, now: Date): Promise<JokersView> {
    const { earned, run, cells, ledger } = await this.earningsOf(groupId, memberId, now);
    const today = currentDay(cells, now);
    const usedToday = today && ledger.used.find((item) => item.dayIndex === today.dayIndex)?.kind;
    return {
      available: Math.max(0, earned + ledger.received - ledger.given - ledger.used.length),
      nextIn: jokerStreakLength - run,
      streakLength: jokerStreakLength,
      used: ledger.used,
      ...(today
        ? {
            today: {
              dayIndex: today.dayIndex,
              done: Boolean(await this.submissions.get(groupId, today.dayIndex, memberId)),
              ...(usedToday ? { used: usedToday } : {}),
            },
          }
        : {}),
    };
  }

  private async earningsOf(groupId: string, memberId: string, now: Date) {
    const [cells, member] = await Promise.all([this.cells.list(groupId), this.members.get(groupId, memberId)]);
    const opened = cells.filter((cell) => cell.state === 'open');
    const photos = await this.submissions.listMember(groupId, memberId, cells.length);
    const ledger = ledgerOf(member);
    const progress = earnedJokers({
      photos: photos.filter((photo) => photo.status === 'visible'),
      skips: ledger.used.filter((item) => item.kind === 'skip').map((item) => item.dayIndex),
      openedAt: new Map(opened.map((cell) => [cell.dayIndex, cell.openedAt ?? cell.opensAt])),
      now,
    });
    return { ...progress, cells, ledger };
  }

  private async playerOf(subject: SessionSubject, groupId: string, now: Date): Promise<string> {
    const group = await this.groups.getFor(subject, groupId);
    const viewer = await this.photos.viewerOf(subject.kind, subject.id, group);
    if (!viewer.memberId) {
      throw new ForbiddenException('not_playing');
    }
    if (group.status === 'finished') {
      throw new ConflictException('game_finished');
    }
    await this.engine.advance(groupId, now);
    return viewer.memberId;
  }
}

/** The latest day that has come, if it is open: jokers act on today only. */
function currentDay(cells: Cell[], now: Date): Cell | undefined {
  const due = cells.filter((cell) => cell.opensAt.getTime() <= now.getTime());
  const latest = due[due.length - 1];
  return latest?.state === 'open' ? latest : undefined;
}

function parseUse(body: unknown): { kind: JokerKind; to?: string } {
  const value = (body ?? {}) as { kind?: unknown; to?: unknown };
  if (value.kind === 'skip' || value.kind === 'double') {
    return { kind: value.kind };
  }
  if (value.kind === 'gift' && typeof value.to === 'string' && /^[a-f0-9]{20}$/.test(value.to)) {
    return { kind: 'gift', to: value.to };
  }
  throw new BadRequestException('invalid_joker');
}
