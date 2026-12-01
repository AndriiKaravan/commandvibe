import { groupTag } from '../common/observability';
import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  Inject,
  Injectable,
  Logger,
  NotFoundException,
  Optional,
  UnprocessableEntityException,
} from '@nestjs/common';
import { CLOCK } from '../auth/session.service';
import { Group, Member, SantaEntry, SantaSettings, SessionSubject } from '../data/models';
import { GROUPS, GroupRepository, MEMBERS, MemberRepository, SANTA, SantaRepository } from '../data/repositories';
import { GAME_EVENTS, RANDOM } from '../game/game.tokens';
import { GameEvents } from '../game/game-events';
import { isValidDate, localDate } from '../game/game-time';
import { GroupsService } from '../groups/groups.service';
import { NOTIFICATION_SINK, NotificationSink } from '../notifications/notification-sink';
import { drawCycle, minSantaParticipants } from './santa-draw';

export const maxWishlist = 500;
export const maxHint = 200;
export const maxHints = 3;
export const maxBudget = 60;

export interface SantaSetupInput {
  drawAt?: unknown;
  budget?: unknown;
  exchangeDate?: unknown;
}

interface PersonView {
  memberId: string;
  displayName: string;
  avatar?: string;
}

/** What one person may see of the group's Santa; other givers' receivers never appear. */
export type SantaView =
  | { enabled: false }
  | {
      enabled: true;
      drawAt: string;
      budget?: string;
      exchangeDate?: string;
      drawn: boolean;
      /** When the draw was held; present once it has been. */
      drawnAt?: string;
      tooFew: boolean;
      participants: number;
      /** Organizer only: who takes part, never who gives to whom. */
      names?: string[];
      me?: { wishlist: string };
      assignment?: PersonView & { wishlist: string; hintsSent: string[] };
      hintsReceived: string[];
      revealedGiver?: PersonView;
    };

/** The organizer's draw date, budget and exchange day; participation, wishlists, the draw and hints. */
@Injectable()
export class SantaService {
  private readonly log = new Logger(SantaService.name);

  constructor(
    @Inject(GROUPS) private readonly groups: GroupRepository,
    @Inject(MEMBERS) private readonly members: MemberRepository,
    @Inject(SANTA) private readonly santa: SantaRepository,
    @Inject(CLOCK) private readonly clock: () => Date,
    @Inject(RANDOM) private readonly random: () => number,
    @Inject(GAME_EVENTS) private readonly events: GameEvents,
    private readonly groupsService: GroupsService,
    @Optional() @Inject(NOTIFICATION_SINK) private readonly notifications?: NotificationSink,
  ) {}

  async configure(ownerUid: string, groupId: string, input: SantaSetupInput): Promise<SantaView> {
    const group = await this.groupsService.owned(ownerUid, groupId);
    // Read and written together: a draw landing meanwhile keeps its date and is never repeated.
    let settings: SantaSettings | undefined;
    await this.groups.changeSanta(groupId, (current) => (settings = this.parseSettings(input ?? {}, current)));
    this.changed(groupId);
    return this.viewFor({ kind: 'organizer', id: ownerUid }, { ...group, santa: settings });
  }

  /** Turns Santa off and forgets the wishlists; only before the draw, so no gift is left hanging. */
  async disable(ownerUid: string, groupId: string): Promise<void> {
    const group = await this.groupsService.owned(ownerUid, groupId);
    if (group.santa?.drawnAt) {
      throw new ConflictException('santa_drawn');
    }
    await this.santa.deleteAll(groupId);
    await this.groups.update(groupId, { santa: undefined });
    this.changed(groupId);
  }

  async view(subject: SessionSubject, groupId: string): Promise<SantaView> {
    return this.viewFor(subject, await this.groupsService.getFor(subject, groupId));
  }

  async join(subject: SessionSubject, groupId: string, rawWishlist: unknown): Promise<SantaView> {
    const { group, member } = await this.participant(subject, groupId);
    const wishlist = cleanText(rawWishlist, maxWishlist, 'invalid_wishlist');
    await this.santa.change(groupId, member.id, (existing, drawnAt) => {
      if (!existing && drawnAt) {
        throw new ConflictException('santa_drawn');
      }
      return existing
        ? { ...existing, wishlist }
        : { groupId, memberId: member.id, wishlist, joinedAt: this.clock(), hints: [] };
    });
    this.changed(groupId);
    return this.viewFor(subject, group);
  }

  async leave(subject: SessionSubject, groupId: string): Promise<void> {
    const { group, member } = await this.participant(subject, groupId);
    if (group.santa?.drawnAt) {
      throw new ConflictException('santa_drawn');
    }
    await this.santa.delete(groupId, member.id);
    this.changed(groupId);
  }

  /** The organizer draws now instead of waiting for the date. */
  async drawNow(ownerUid: string, groupId: string): Promise<SantaView> {
    const group = await this.groupsService.owned(ownerUid, groupId);
    if (!group.santa) {
      throw new NotFoundException('santa_off');
    }
    if (group.santa.drawnAt) {
      throw new ConflictException('santa_drawn');
    }
    const ids = await this.activeParticipants(group);
    if (!(await this.draw(group, drawCycle(ids, this.random)))) {
      throw new ConflictException('santa_drawn');
    }
    return this.viewFor({ kind: 'organizer', id: ownerUid }, (await this.groups.get(groupId)) ?? group);
  }

  async hint(subject: SessionSubject, groupId: string, rawText: unknown): Promise<void> {
    const { member } = await this.participant(subject, groupId);
    const text = cleanText(rawText, maxHint, 'invalid_hint');
    const entry = await this.santa.change(groupId, member.id, (current) => {
      if (!current?.receiverMemberId) {
        throw new ConflictException('santa_not_drawn');
      }
      if (current.hints.length >= maxHints) {
        throw new UnprocessableEntityException('santa_hints_used');
      }
      return { ...current, hints: [...current.hints, { text, at: this.clock() }] };
    });
    await this.notifications?.santaHint(groupId, entry!.receiverMemberId!, entry!.hints.length - 1);
    this.changed(groupId);
  }

  /** Called by the Scheduler tick: draws every group whose date came, or tells the organizer there are too few. */
  async run(now: Date): Promise<number> {
    let drawn = 0;
    for (const group of await this.groups.listSantaDue(now)) {
      try {
        const ids = await this.activeParticipants(group);
        if (ids.length < minSantaParticipants) {
          const marked = await this.groups.changeSanta(group.id, (current) =>
            current && !current.tooFewAt && !current.drawnAt ? { ...current, tooFewAt: now } : undefined,
          );
          if (marked) {
            await this.notifications?.santaTooFew(group.id, now);
            this.changed(group.id);
          }
          continue;
        }
        drawn += (await this.draw(group, drawCycle(ids, this.random))) ? 1 : 0;
      } catch (error) {
        this.log.error(
          `santa draw failed for group ${groupTag(group.id)}`,
          error instanceof Error ? error.stack : String(error),
        );
      }
    }
    return drawn;
  }

  private async draw(group: Group, pairs: Map<string, string>): Promise<boolean> {
    const drawnAt = this.clock();
    if (!(await this.santa.assign(group.id, pairs, drawnAt))) {
      return false;
    }
    await this.notifications?.santaDrawn(group.id, [...pairs.keys()]);
    this.changed(group.id);
    return true;
  }

  /** Participants who still play; someone removed in the meantime is not drawn. */
  private async activeParticipants(group: Group): Promise<string[]> {
    const active = new Set((await this.members.list(group.id)).filter((m) => m.status === 'active').map((m) => m.id));
    return (await this.santa.list(group.id)).map((e) => e.memberId).filter((id) => active.has(id));
  }

  private async participant(subject: SessionSubject, groupId: string): Promise<{ group: Group; member: Member }> {
    const group = await this.groupsService.getFor(subject, groupId);
    if (!group.santa) {
      throw new NotFoundException('santa_off');
    }
    const member = await this.memberOf(subject, group.id);
    if (!member) {
      throw new ForbiddenException('not_playing');
    }
    return { group, member };
  }

  private async memberOf(subject: SessionSubject, groupId: string): Promise<Member | undefined> {
    const member =
      subject.kind === 'member'
        ? await this.members.get(groupId, subject.id)
        : (await this.members.list(groupId)).find((m) => m.organizerUid === subject.id);
    return member?.status === 'active' ? member : undefined;
  }

  private async viewFor(subject: SessionSubject, group: Group): Promise<SantaView> {
    const settings = group.santa;
    if (!settings) {
      return { enabled: false };
    }
    const [entries, members, me] = await Promise.all([
      this.santa.list(group.id),
      this.members.list(group.id),
      this.memberOf(subject, group.id),
    ]);
    const person = (id: string): PersonView | undefined => {
      const found = members.find((m) => m.id === id && m.status === 'active');
      return found && { memberId: found.id, displayName: found.displayName, avatar: found.avatar };
    };
    const mine = me && entries.find((e) => e.memberId === me.id);
    const receiver = mine?.receiverMemberId ? person(mine.receiverMemberId) : undefined;
    const receiverEntry = receiver && entries.find((e) => e.memberId === receiver.memberId);
    const myGiver = me && entries.find((e) => e.receiverMemberId === me.id);
    const revealed = settings.exchangeDate && localDate(this.clock(), group.timezone) >= settings.exchangeDate;
    const isOwner = subject.kind === 'organizer' && subject.id === group.ownerUid;
    return {
      enabled: true,
      drawAt: settings.drawAt.toISOString(),
      budget: settings.budget,
      exchangeDate: settings.exchangeDate,
      drawn: settings.drawnAt !== undefined,
      ...(settings.drawnAt && { drawnAt: settings.drawnAt.toISOString() }),
      tooFew: settings.tooFewAt !== undefined,
      participants: entries.length,
      names: isOwner
        ? entries.map((e) => person(e.memberId)?.displayName).filter((n): n is string => n !== undefined)
        : undefined,
      me: mine ? { wishlist: mine.wishlist } : undefined,
      assignment:
        receiver && receiverEntry
          ? { ...receiver, wishlist: receiverEntry.wishlist, hintsSent: mine!.hints.map((h) => h.text) }
          : undefined,
      hintsReceived: myGiver ? myGiver.hints.map((h) => h.text) : [],
      revealedGiver: revealed && myGiver ? person(myGiver.memberId) : undefined,
    };
  }

  /** After the draw only the budget and the exchange day can change. */
  private parseSettings(input: SantaSetupInput, current: SantaSettings | undefined): SantaSettings {
    const drawAt = typeof input.drawAt === 'string' ? new Date(input.drawAt) : undefined;
    if (!drawAt || Number.isNaN(drawAt.getTime())) {
      throw new BadRequestException('invalid_draw_at');
    }
    const budget =
      input.budget === undefined || input.budget === null
        ? undefined
        : cleanText(input.budget, maxBudget, 'invalid_budget');
    const exchangeDate =
      input.exchangeDate === undefined || input.exchangeDate === null ? undefined : input.exchangeDate;
    if (exchangeDate !== undefined && (typeof exchangeDate !== 'string' || !isValidDate(exchangeDate))) {
      throw new BadRequestException('invalid_exchange_date');
    }
    if (current?.drawnAt) {
      return { ...current, budget, exchangeDate: exchangeDate as string | undefined };
    }
    // A new date gives the draw another chance after "too few".
    return { drawAt, budget, exchangeDate: exchangeDate as string | undefined };
  }

  private changed(groupId: string): void {
    this.events.publish(groupId, 'santa.changed', {});
  }
}

/** Trimmed text of 1 to [max] characters (code points, so emoji count once). */
function cleanText(raw: unknown, max: number, code: string): string {
  const text = typeof raw === 'string' ? raw.trim() : '';
  if (text.length === 0 || [...text].length > max) {
    throw new BadRequestException(code);
  }
  return text;
}

export type { SantaEntry };
