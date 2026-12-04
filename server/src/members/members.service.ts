import { FirebaseService } from '../firebase/firebase.service';
import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  GoneException,
  HttpException,
  HttpStatus,
  Inject,
  Injectable,
  NotFoundException,
  Optional,
  UnauthorizedException,
  UnprocessableEntityException,
} from '@nestjs/common';
import { randomBytes } from 'node:crypto';
import { CLOCK, IssuedTokens, SessionService } from '../auth/session.service';
import { hashToken } from '../common/tokens';
import { Group, Language, Member, PersonalInvite, SessionSubject, languageOf, nameKeyOf } from '../data/models';
import {
  GROUPS,
  GroupRepository,
  MEMBERS,
  MemberRepository,
  NameTakenError,
  SANTA,
  SantaRepository,
  AccountTakenError,
  TelegramTakenError,
} from '../data/repositories';
import { minSantaParticipants, withoutMember } from '../santa/santa-draw';
import { localDate } from '../game/game-time';
import { NOTIFICATION_SINK, NotificationSink } from '../notifications/notification-sink';
import { GroupsService } from '../groups/groups.service';
import { isAvatarId } from './avatars';
import { PushService } from '../shared/push';
import { PinService } from './pin.service';
import { AccountRelease } from './account-release';

/** Side effects of membership changes; realtime implements it. */
export interface MemberEvents {
  joined(groupId: string, memberId: string, pending: boolean): void;
  approved(groupId: string, memberId: string): void;
  removed(groupId: string, memberId: string): void;
}

export const MEMBER_EVENTS = Symbol('MemberEvents');

/** Deletes what a member left behind (photos, complaints) when they are removed. */
export interface MemberDataCleanup {
  deleteMemberData(groupId: string, memberId: string): Promise<void>;
}

export const MEMBER_DATA_CLEANUP = Symbol('MemberDataCleanup');

export interface InvitePreview {
  groupName: string;
  memberCount: number;
  approveNew: boolean;
  language: Language;
  /** Set for a personal link: the name the organizer wrote, which the person joins under. */
  personalName?: string;
  /** Only for the organizer who owns the group, so their device can open it; nobody else learns it from a link. */
  groupId?: string;
}

export type MemberView = Pick<
  Member,
  'id' | 'groupId' | 'displayName' | 'status' | 'department' | 'avatar' | 'isOrganizer'
>;

export function memberView(member: Member): MemberView {
  const { id, groupId, displayName, status, department, avatar, isOrganizer } = member;
  return { id, groupId, displayName, status, department, avatar, isOrganizer };
}

/** What the group sees where a member deleted their data. */
export const deletedMemberName = 'Учасник видалений';
const maxName = 40;
const maxPinFailures = 5;
const pinLockSeconds = 15 * 60;

/** `<groupId>_<secret>`: a personal link; group links are 22 characters and never this long. */
const personalLink = /^([a-f0-9]{20})_([A-Za-z0-9_-]{22})$/;

/** One group a linked account plays in: only what a person needs to pick it. */
export interface AccountGroup {
  groupId: string;
  groupName: string;
  displayName: string;
}

@Injectable()
export class MembersService {
  constructor(
    @Inject(GROUPS) private readonly groups: GroupRepository,
    @Inject(MEMBERS) private readonly members: MemberRepository,
    private readonly groupsService: GroupsService,
    private readonly sessions: SessionService,
    private readonly pins: PinService,
    @Inject(MEMBER_EVENTS) private readonly events: MemberEvents,
    @Inject(CLOCK) private readonly now: () => Date,
    @Inject(MEMBER_DATA_CLEANUP) private readonly cleanup: MemberDataCleanup,
    @Optional() @Inject(NOTIFICATION_SINK) private readonly notifications?: NotificationSink,
    @Optional() private readonly push?: PushService,
    @Optional() @Inject(SANTA) private readonly santa?: SantaRepository,
    @Optional() private readonly firebase?: FirebaseService,
    @Optional() private readonly accounts?: AccountRelease,
  ) {}

  /** Links the caller's Google or Apple account, so a new device needs no PIN; one member per account in a group. */
  async linkAccount(subject: SessionSubject, groupId: string, idToken: unknown): Promise<void> {
    const member = await this.ownMember(subject, groupId);
    const account = await this.verifiedAccount(idToken);
    const others = (await this.members.list(groupId)).filter(
      (m) => m.id !== member.id && m.status !== 'removed' && m.account?.uid === account.uid,
    );
    if (others.length > 0) {
      throw new ConflictException('account_taken');
    }
    try {
      await this.members.update(groupId, member.id, { account: { ...account, linkedAt: this.now() } });
    } catch (error) {
      if (error instanceof AccountTakenError) {
        throw new ConflictException('account_taken');
      }
      throw error;
    }
  }

  async unlinkAccount(subject: SessionSubject, groupId: string): Promise<void> {
    const member = await this.ownMember(subject, groupId);
    await this.members.update(groupId, member.id, { account: undefined });
    await this.accounts?.release(member.account?.uid);
  }

  async accountOf(subject: SessionSubject, groupId: string): Promise<{ provider: 'google' | 'apple' | null }> {
    return { provider: (await this.ownMember(subject, groupId)).account?.provider ?? null };
  }

  /** Sign-in from a new device with the linked account; the group link says which group. */
  async loginWithAccount(
    token: string,
    idToken: unknown,
    deviceInfo: string,
  ): Promise<IssuedTokens & { member: MemberView }> {
    const group = await this.openGroup(token);
    const { uid } = await this.verifiedAccount(idToken);
    const member = (await this.members.list(group.id)).find((m) => m.account?.uid === uid && m.status !== 'removed');
    if (!member) {
      throw new NotFoundException('account_unlinked');
    }
    return { ...(await this.issue(member, deviceInfo)), member: memberView(member) };
  }

  /** The groups this Google or Apple account plays in, for someone who has no invite link at hand. */
  async accountGroups(idToken: unknown): Promise<AccountGroup[]> {
    const { uid } = await this.verifiedAccount(idToken);
    const memberships = (await this.members.listByAccount(uid)).filter((m) => m.status !== 'removed');
    const found = await Promise.all(
      memberships.map(async (member) => {
        const group = await this.groups.get(member.groupId);
        return group && { groupId: group.id, groupName: group.name, displayName: member.displayName };
      }),
    );
    return found.filter((entry): entry is AccountGroup => !!entry);
  }

  /** Signs a linked member into one of their groups; neither the invite link nor the PIN is needed. */
  async enterByAccount(
    idToken: unknown,
    groupId: unknown,
    deviceInfo: string,
  ): Promise<IssuedTokens & { member: MemberView }> {
    const { uid } = await this.verifiedAccount(idToken);
    const member = (await this.members.listByAccount(uid)).find((m) => m.groupId === groupId && m.status !== 'removed');
    if (!member || !(await this.groups.get(member.groupId))) {
      throw new NotFoundException('account_unlinked');
    }
    return { ...(await this.issue(member, deviceInfo)), member: memberView(member) };
  }

  private async ownMember(subject: SessionSubject, groupId: string): Promise<Member> {
    if (subject.kind !== 'member' || subject.groupId !== groupId) {
      throw new ForbiddenException('member_only');
    }
    const member = await this.members.get(groupId, subject.id);
    if (!member || member.status === 'removed') {
      throw new ForbiddenException();
    }
    return member;
  }

  private async verifiedAccount(idToken: unknown): Promise<{ uid: string; provider: 'google' | 'apple' }> {
    if (typeof idToken !== 'string' || idToken.length === 0 || idToken.length > 4096 || !this.firebase) {
      throw new UnauthorizedException();
    }
    const user = await this.firebase.verifyIdToken(idToken);
    const provider = user.provider === 'google.com' ? 'google' : user.provider === 'apple.com' ? 'apple' : undefined;
    if (!provider) {
      throw new UnprocessableEntityException('provider_not_supported');
    }
    return { uid: user.uid, provider };
  }

  /** Takes the member out of Secret Santa; after the draw their giver gets their receiver. */
  private async leaveSanta(groupId: string, memberId: string): Promise<void> {
    if (!this.santa) {
      return;
    }
    const entries = await this.santa.list(groupId);
    for (const { giver, receiver } of withoutMember(entries, memberId)) {
      // Only the receiver changes; a wishlist or hint written meanwhile stays.
      await this.santa.change(
        groupId,
        giver,
        (entry) => entry && { ...entry, receiverMemberId: receiver, hints: receiver ? [] : entry.hints },
      );
    }
    await this.santa.change(groupId, memberId, () => null);
    await this.cancelSantaIfTooFew(groupId);
  }

  /**
   * With two left each would know their giver, so the draw is called off and nobody is named. Read after the
   * repair rather than before it, so two removals at once cannot both see enough people and skip it.
   */
  private async cancelSantaIfTooFew(groupId: string): Promise<void> {
    const group = await this.groups.get(groupId);
    const drawnAt = group?.santa?.drawnAt;
    if (!group || !drawnAt) {
      return;
    }
    // From the exchange day the givers are revealed anyway: nothing left to protect (owner, 30.11).
    const exchangeDate = group.santa?.exchangeDate;
    if (exchangeDate && localDate(this.now(), group.timezone) >= exchangeDate) {
      return;
    }
    const active = new Set((await this.members.list(groupId)).filter((m) => m.status === 'active').map((m) => m.id));
    const ring = (await this.santa!.list(groupId)).filter((e) => e.receiverMemberId && active.has(e.memberId));
    if (ring.length >= minSantaParticipants) {
      return;
    }
    // Settings first: if the next step fails, Santa is already off rather than drawn with no entries.
    await this.groups.update(groupId, { santa: undefined });
    await this.santa!.deleteAll(groupId);
    await this.notifications?.santaCancelled(
      groupId,
      ring.map((e) => e.memberId),
      drawnAt,
    );
  }

  async preview(token: string, viewerOrganizerUid?: string): Promise<InvitePreview> {
    const { group, personal } = await this.openInvite(token);
    const members = await this.members.list(group.id);
    return {
      groupName: group.name,
      memberCount: members.filter((m) => m.status === 'active').length,
      approveNew: group.settings.approveNew,
      language: languageOf(group),
      ...(personal ? { personalName: personal.name } : {}),
      ...(viewerOrganizerUid !== undefined && viewerOrganizerUid === group.ownerUid ? { groupId: group.id } : {}),
    };
  }

  async join(
    token: string,
    rawName: string,
    department: string | undefined,
    deviceInfo: string,
    consentVersion?: unknown,
    telegramUserId?: string,
  ): Promise<IssuedTokens & { member: MemberView }> {
    const { group, personal } = await this.openInvite(token);
    const displayName = personal ? personal.name : this.validName(rawName);
    const consent = this.consentOf(consentVersion);
    if (department !== undefined && department !== null && !group.settings.departments.includes(department)) {
      throw new UnprocessableEntityException('invalid_department');
    }
    const current = (await this.members.list(group.id)).filter((m) => m.status !== 'removed');
    if (telegramUserId && current.some((m) => m.telegramUserId === telegramUserId)) {
      throw new ConflictException('telegram_taken');
    }
    if (current.length >= group.settings.memberLimit) {
      throw new UnprocessableEntityException('group_full');
    }
    const member = await this.createMember({
      id: randomBytes(10).toString('hex'),
      groupId: group.id,
      displayName,
      nameKey: nameKeyOf(displayName),
      department: department ?? undefined,
      // The organizer named this person already: no second approval.
      status: group.settings.approveNew && !personal ? 'pending' : 'active',
      isOrganizer: false,
      consent,
      ...(telegramUserId && { telegramUserId }),
      createdAt: this.now(),
    });
    if (personal && !(await this.groups.usePersonalInvite(group.id, personal.codeHash, member.id))) {
      // Someone joined with the same link a moment earlier.
      await this.members.update(group.id, member.id, { status: 'removed' });
      throw new GoneException('personal_link_used');
    }
    this.events.joined(group.id, member.id, member.status === 'pending');
    if (member.status === 'pending') {
      await this.notifications?.pendingMember(group.id, member.id);
    }
    return { ...(await this.issue(member, deviceInfo)), member: memberView(member) };
  }

  /**
   * One tap from a finished game into the organizer's next one with the same team. Only the player's
   * own name, avatar and department go across, and only because they asked; photos and points stay behind.
   */
  async joinNextGame(
    subject: SessionSubject,
    groupId: string,
    consentVersion: unknown,
    deviceInfo: string,
  ): Promise<IssuedTokens & { member: MemberView }> {
    const old = await this.ownMember(subject, groupId);
    if (old.status !== 'active') {
      throw new ForbiddenException();
    }
    const nextId = (await this.groups.get(groupId))?.nextGame?.groupId;
    const next = nextId ? await this.groups.get(nextId) : undefined;
    if (!next || next.deletion) {
      throw new NotFoundException('no_next_game');
    }
    if (next.inviteClosed) {
      throw new GoneException('invite_closed');
    }
    const consent = this.consentOf(consentVersion);
    const current = (await this.members.list(next.id)).filter((m) => m.status !== 'removed');
    if (current.length >= next.settings.memberLimit) {
      throw new UnprocessableEntityException('group_full');
    }
    const department =
      old.department && next.settings.departments.includes(old.department) ? old.department : undefined;
    const member = await this.createMember({
      id: randomBytes(10).toString('hex'),
      groupId: next.id,
      displayName: old.displayName,
      nameKey: old.nameKey,
      ...(department && { department }),
      // A photo avatar belongs to the old group's files; only the built-in ones travel.
      ...(old.avatar && isAvatarId(old.avatar) && { avatar: old.avatar }),
      status: next.settings.approveNew ? 'pending' : 'active',
      isOrganizer: false,
      consent,
      createdAt: this.now(),
    });
    this.events.joined(next.id, member.id, member.status === 'pending');
    if (member.status === 'pending') {
      await this.notifications?.pendingMember(next.id, member.id);
    }
    return { ...(await this.issue(member, deviceInfo)), member: memberView(member) };
  }

  private consentOf(version: unknown): { at: Date; version: string } {
    if (typeof version !== 'string' || version.length === 0 || version.length > 32) {
      throw new UnprocessableEntityException('consent_required');
    }
    return { at: this.now(), version };
  }

  /** Mini App sign-in for a Telegram user bound to a member of this group; no PIN, no name asked. */
  async loginWithTelegram(
    token: string,
    telegramUserId: string,
    deviceInfo: string,
  ): Promise<IssuedTokens & { member: MemberView }> {
    const group = await this.openGroup(token);
    const member = (await this.members.list(group.id)).find(
      (m) => m.telegramUserId === telegramUserId && m.status !== 'removed',
    );
    if (!member) {
      throw new NotFoundException('telegram_unlinked');
    }
    return { ...(await this.issue(member, deviceInfo)), member: memberView(member) };
  }

  async setPin(member: Pick<Member, 'id' | 'groupId'>, pin: string): Promise<void> {
    if (typeof pin !== 'string' || !/^\d{4}$/.test(pin)) {
      throw new UnprocessableEntityException('pin_must_be_4_digits');
    }
    await this.members.updateSecrets(member.groupId, member.id, {
      pinHash: await this.pins.hash(pin),
      pinFailures: 0,
      lockedUntil: undefined,
    });
  }

  /** The caller's own avatar; an organizer who does not play has no member to give one to. */
  async setAvatar(subject: SessionSubject, groupId: string, avatar: unknown): Promise<void> {
    if (avatar !== null && !isAvatarId(avatar)) {
      throw new BadRequestException('invalid_avatar');
    }
    const group = await this.groupsService.getFor(subject, groupId);
    const member =
      subject.kind === 'member'
        ? await this.members.get(group.id, subject.id)
        : (await this.members.list(group.id)).find((m) => m.organizerUid === subject.id);
    if (!member || member.status !== 'active') {
      throw new ForbiddenException('not_playing');
    }
    await this.members.update(group.id, member.id, { avatar: avatar ?? undefined });
  }

  /** "I am already in the game": name + PIN on another device. */
  async returning(
    token: string,
    rawName: string,
    pin: string,
    deviceInfo: string,
    telegramUserId?: string,
  ): Promise<IssuedTokens & { member: MemberView }> {
    const displayName = this.validName(rawName);
    if (typeof pin !== 'string' || !/^\d{4}$/.test(pin)) {
      throw new UnprocessableEntityException('pin_must_be_4_digits');
    }
    const group = await this.openGroup(token);
    const member = await this.members.findByName(group.id, nameKeyOf(displayName));
    const known =
      member && member.status !== 'removed' ? (await this.members.secrets(group.id, member.id)).pinHash : undefined;
    if (!member || !known) {
      throw new UnauthorizedException({ code: 'no_such_login' });
    }
    const now = this.now();
    // The attempt is counted before the slow hash check, so parallel guesses cannot share one counter value.
    const reserved = await this.members.reservePinAttempt(
      group.id,
      member.id,
      now,
      maxPinFailures,
      pinLockSeconds * 1000,
    );
    if (reserved.kind === 'locked') {
      throw this.locked(reserved.lockedUntil.getTime() - now.getTime());
    }
    if (!reserved.pinHash || !(await this.pins.verify(reserved.pinHash, String(pin ?? '')))) {
      if (reserved.attempt >= maxPinFailures) {
        throw this.locked(pinLockSeconds * 1000);
      }
      throw new UnauthorizedException({ code: 'wrong_pin', attemptsLeft: maxPinFailures - reserved.attempt });
    }
    await this.members.updateSecrets(group.id, member.id, { pinFailures: 0, lockedUntil: undefined });
    if (telegramUserId && member.telegramUserId !== telegramUserId) {
      await this.bindTelegram(group.id, member, telegramUserId);
    }
    return { ...(await this.issue(member, deviceInfo)), member: memberView(member) };
  }

  /** Binds the Telegram account to a member who proved themselves with their PIN. */
  private async bindTelegram(groupId: string, member: Member, telegramUserId: string): Promise<void> {
    const others = (await this.members.list(groupId)).filter((m) => m.id !== member.id && m.status !== 'removed');
    if (others.some((m) => m.telegramUserId === telegramUserId)) {
      throw new ConflictException('telegram_taken');
    }
    try {
      await this.members.update(groupId, member.id, { telegramUserId });
    } catch (error) {
      if (error instanceof TelegramTakenError) {
        throw new ConflictException('telegram_taken');
      }
      throw error;
    }
  }

  async approve(ownerUid: string, groupId: string, memberId: string): Promise<void> {
    const member = await this.ownedMember(ownerUid, groupId, memberId);
    if (member.status === 'pending') {
      await this.members.update(groupId, memberId, { status: 'active' });
      this.events.approved(groupId, memberId);
    }
  }

  async remove(ownerUid: string, groupId: string, memberId: string): Promise<void> {
    const member = await this.ownedMember(ownerUid, groupId, memberId);
    // Persist first: the realtime check reads the status when the socket reconnects.
    await this.members.update(groupId, memberId, {
      status: 'removed',
      telegramUserId: undefined,
      telegramDm: undefined,
      telegramDmLink: undefined,
      account: undefined,
    });
    await this.sessions.revokeSubject(memberId);
    await this.cleanup.deleteMemberData(groupId, memberId);
    await this.leaveSanta(groupId, memberId);
    await this.accounts?.release(member.account?.uid);
    this.events.removed(groupId, memberId);
  }

  /**
   * "Delete my data": the member's own content goes, the record stays only as an anonymous, removed one.
   * Sessions end last, so a failed cleanup leaves the person able to call this again.
   */
  async deleteSelf(subject: SessionSubject, groupId: string): Promise<void> {
    if (subject.kind !== 'member' || subject.groupId !== groupId) {
      throw new ForbiddenException('member_only');
    }
    const member = await this.members.get(groupId, subject.id);
    const retry = member?.nameKey === `deleted_${subject.id}`;
    if (!member || (member.status === 'removed' && !retry)) {
      throw new ForbiddenException();
    }
    if (!retry) {
      // Persist first: the realtime check reads the status when the socket reconnects.
      await this.members.update(groupId, member.id, {
        status: 'removed',
        displayName: deletedMemberName,
        nameKey: `deleted_${member.id}`,
        avatar: undefined,
        department: undefined,
        telegramUserId: undefined,
        telegramDm: undefined,
        telegramDmLink: undefined,
        account: undefined,
        blockedMemberIds: undefined,
      });
      // Right after the unlink: a retry no longer sees the uid.
      await this.accounts?.release(member.account?.uid);
    }
    await this.cleanup.deleteMemberData(groupId, member.id);
    await this.groups.forgetPersonalInvitesOf(groupId, member.id);
    await this.leaveSanta(groupId, member.id);
    await this.members.updateSecrets(groupId, member.id, {
      pinHash: undefined,
      pinFailures: 0,
      lockedUntil: undefined,
    });
    await this.push?.removeAllOf(`m:${member.id}`);
    await this.sessions.eraseSubject(member.id);
    this.events.removed(groupId, member.id);
  }

  /** A reset means the member's access is in doubt, so the Telegram and account shortcuts go with the PIN. */
  async resetPin(ownerUid: string, groupId: string, memberId: string): Promise<void> {
    const member = await this.ownedMember(ownerUid, groupId, memberId);
    await this.members.updateSecrets(groupId, memberId, { pinHash: undefined, pinFailures: 0, lockedUntil: undefined });
    await this.members.update(groupId, memberId, { telegramUserId: undefined, account: undefined });
    await this.accounts?.release(member.account?.uid);
  }

  async rename(ownerUid: string, groupId: string, memberId: string, rawName: string): Promise<void> {
    await this.ownedMember(ownerUid, groupId, memberId);
    const displayName = this.validName(rawName);
    try {
      await this.members.update(groupId, memberId, { displayName, nameKey: nameKeyOf(displayName) });
    } catch (error) {
      if (error instanceof NameTakenError) {
        throw new ConflictException('name_taken');
      }
      throw error;
    }
  }

  list(groupId: string): Promise<Member[]> {
    return this.members.list(groupId);
  }

  async member(groupId: string, memberId: string): Promise<Member> {
    const member = await this.members.get(groupId, memberId);
    if (!member) {
      throw new NotFoundException();
    }
    return member;
  }

  /** The group of a link used to sign back in: a personal link stays the person's way home after they joined. */
  private async openGroup(token: string): Promise<Group> {
    return (await this.openInvite(token, { signingIn: true })).group;
  }

  /**
   * The group a link leads to. A personal link (`<groupId>_<secret>`) is made for one named
   * person: it works while the group link is closed, but only once.
   */
  private async openInvite(
    token: string,
    options: { signingIn?: boolean } = {},
  ): Promise<{ group: Group; personal?: PersonalInvite }> {
    const personal = typeof token === 'string' ? personalLink.exec(token) : null;
    if (personal) {
      const group = await this.groups.get(personal[1]);
      const invite = group && (await this.groups.getPersonalInvite(group.id, hashToken(personal[2])));
      if (!group || !invite) {
        throw new GoneException('invite_closed');
      }
      if (invite.usedBy && !options.signingIn) {
        throw new GoneException('personal_link_used');
      }
      return { group, personal: invite };
    }
    const group = typeof token === 'string' && token ? await this.groups.findByInviteHash(hashToken(token)) : undefined;
    if (!group || group.inviteClosed || !this.groupsService.matchesInvite(group, token)) {
      throw new GoneException('invite_closed');
    }
    return { group };
  }

  private validName(rawName: unknown): string {
    if (typeof rawName !== 'string') {
      throw new UnprocessableEntityException('invalid_name');
    }
    const displayName = rawName.trim().replace(/\s+/g, ' ');
    if (!displayName || displayName.length > maxName) {
      throw new UnprocessableEntityException('invalid_name');
    }
    return displayName;
  }

  private async createMember(member: Member): Promise<Member> {
    try {
      return await this.members.createUnique(member);
    } catch (error) {
      if (error instanceof NameTakenError) {
        throw new ConflictException('name_taken');
      }
      if (error instanceof TelegramTakenError) {
        throw new ConflictException('telegram_taken');
      }
      throw error;
    }
  }

  private async ownedMember(ownerUid: string, groupId: string, memberId: string): Promise<Member> {
    await this.groupsService.owned(ownerUid, groupId);
    return this.member(groupId, memberId);
  }

  private issue(member: Member, deviceInfo: string): Promise<IssuedTokens> {
    return this.sessions.issue({ kind: 'member', id: member.id, groupId: member.groupId }, deviceInfo ?? '');
  }

  private locked(remainingMs: number): HttpException {
    return new HttpException(
      { code: 'pin_locked', retryAfterSeconds: Math.ceil(remainingMs / 1000) },
      HttpStatus.TOO_MANY_REQUESTS,
    );
  }
}
