import { Prizes } from '../data/models';
import { nextRetentionCheck } from '../retention/retention';
import {
  BadRequestException,
  UnprocessableEntityException,
  ForbiddenException,
  Inject,
  Injectable,
  Logger,
  NotFoundException,
  Optional,
} from '@nestjs/common';
import { randomBytes } from 'node:crypto';
import { CLOCK } from '../auth/session.service';
import { hashToken, inviteTokenFor, newToken, safeEqual } from '../common/tokens';
import { Group, SessionSubject, defaultGroupSettings, nameKeyOf } from '../data/models';
import {
  GROUPS,
  GroupRepository,
  MEMBERS,
  MemberRepository,
  ORGANIZERS,
  OrganizerRepository,
} from '../data/repositories';

export const PUBLIC_APP_URL = Symbol('PUBLIC_APP_URL');

/** The server key the invite tokens are derived from (Secret Manager in production). */
export const INVITE_LINK_KEY = Symbol('INVITE_LINK_KEY');

/** Used where no key is configured: tests and local runs, never Cloud Run. */
const localInviteKey = 'local-invite-link-key-not-for-production';

const maxRememberedResets = 20;

export interface CreateGroupInput {
  name: string;
  timezone: string;
  playsToo?: boolean;
  approveNew?: boolean;
  /** The organizer's app language; anything else falls back to Ukrainian. */
  language?: unknown;
}

export interface GroupSummary {
  id: string;
  name: string;
  status: Group['status'];
  activeMembers: number;
  createdAt: Date;
}

export interface GroupWithInvite {
  group: Group;
  inviteUrl: string;
}

const maxGroupName = 60;

function isTimeZone(value: string): boolean {
  try {
    new Intl.DateTimeFormat('en', { timeZone: value });
    return true;
  } catch {
    return false;
  }
}

const maxPersonalLinks = 100;
const maxMemberName = 40;

@Injectable()
export class GroupsService {
  constructor(
    @Inject(GROUPS) private readonly groups: GroupRepository,
    @Inject(MEMBERS) private readonly members: MemberRepository,
    @Inject(ORGANIZERS) private readonly organizers: OrganizerRepository,
    @Inject(CLOCK) private readonly now: () => Date,
    @Inject(PUBLIC_APP_URL) private readonly publicAppUrl: string,
    @Optional() @Inject(INVITE_LINK_KEY) private readonly inviteKey: string = localInviteKey,
  ) {}

  private readonly logger = new Logger(GroupsService.name);

  async create(ownerUid: string, input: CreateGroupInput): Promise<GroupWithInvite> {
    const name = typeof input?.name === 'string' ? input.name.trim() : '';
    if (!name || name.length > maxGroupName) {
      throw new BadRequestException('invalid_name');
    }
    if (typeof input.timezone !== 'string' || !isTimeZone(input.timezone)) {
      throw new BadRequestException('invalid_timezone');
    }
    const id = randomBytes(10).toString('hex');
    const token = inviteTokenFor(this.inviteKey, id, 1);
    const group: Group = {
      id,
      ownerUid,
      name,
      timezone: input.timezone,
      status: 'draft',
      settings: {
        ...defaultGroupSettings,
        approveNew: input.approveNew === true,
        language: input.language === 'en' ? 'en' : 'uk',
      },
      inviteTokenHash: hashToken(token),
      inviteClosed: false,
      inviteEpoch: 1,
      createdAt: this.now(),
    };
    group.retentionCheckAt = nextRetentionCheck(group);
    await this.groups.create(group);
    if (input.playsToo !== false) {
      await this.addOrganizerAsMember(group);
    }
    return { group, inviteUrl: this.inviteUrl(token) };
  }

  /** A new link: the old one and every printed code of it stop working; the new one is stable until the next reset. */
  async rotateInvite(ownerUid: string, groupId: string): Promise<GroupWithInvite> {
    const group = await this.owned(ownerUid, groupId);
    const epoch = (group.inviteEpoch ?? 0) + 1;
    const token = inviteTokenFor(this.inviteKey, groupId, epoch);
    const resets = [...(group.inviteResets ?? []), { at: this.now(), by: ownerUid }].slice(-maxRememberedResets);
    const patch = { inviteTokenHash: hashToken(token), inviteClosed: false, inviteEpoch: epoch, inviteResets: resets };
    await this.groups.update(groupId, patch);
    this.logger.log(`invite.reset group=${groupId} by=${ownerUid} epoch=${epoch}`);
    return { group: { ...group, ...patch }, inviteUrl: this.inviteUrl(token) };
  }

  /**
   * The link as it is now, without changing it. Missing for a closed invite and for a group whose link was made
   * before links could be derived: those need one reset.
   */
  /** The open invite token of a group, for a link the server itself hands to a member; none while the invite is closed. */
  async openInviteToken(groupId: string): Promise<string | undefined> {
    const group = await this.groups.get(groupId);
    if (!group || group.inviteClosed || !group.inviteEpoch) {
      return undefined;
    }
    const token = inviteTokenFor(this.inviteKey, groupId, group.inviteEpoch);
    return hashToken(token) === group.inviteTokenHash ? token : undefined;
  }

  async currentInvite(
    ownerUid: string,
    groupId: string,
  ): Promise<{ inviteUrl?: string; closed: boolean; resets: { at: Date; by: string }[] }> {
    const group = await this.owned(ownerUid, groupId);
    const resets = group.inviteResets ?? [];
    if (group.inviteClosed || !group.inviteEpoch) {
      return { closed: group.inviteClosed, resets };
    }
    const token = inviteTokenFor(this.inviteKey, groupId, group.inviteEpoch);
    // A changed server key would give a link that no longer matches the stored hash.
    if (hashToken(token) !== group.inviteTokenHash) {
      return { closed: false, resets };
    }
    return { inviteUrl: this.inviteUrl(token), closed: false, resets };
  }

  /** Whether [token] is the very link made for the group's current reset count (older groups have no such check). */
  matchesInvite(group: Group, token: string): boolean {
    return !group.inviteEpoch || safeEqual(token, inviteTokenFor(this.inviteKey, group.id, group.inviteEpoch));
  }

  async closeInvite(ownerUid: string, groupId: string): Promise<void> {
    await this.owned(ownerUid, groupId);
    await this.groups.update(groupId, { inviteClosed: true });
  }

  /** The organizer's own groups, newest first; only what a list screen needs. */
  async listOwned(ownerUid: string): Promise<GroupSummary[]> {
    const groups = await this.groups.listByOwner(ownerUid);
    groups.sort((a, b) => b.createdAt.getTime() - a.createdAt.getTime());
    return Promise.all(
      groups.map(async (group) => ({
        id: group.id,
        name: group.name,
        status: group.status,
        activeMembers: (await this.members.list(group.id)).filter((member) => member.status === 'active').length,
        createdAt: group.createdAt,
      })),
    );
  }

  /** Changes one setting the app lets the organizer switch: likes as a count only, or the group language. */
  async updateSettings(ownerUid: string, groupId: string, patch: unknown): Promise<void> {
    const entries = patch !== null && typeof patch === 'object' ? Object.entries(patch) : [];
    const [key, value] = entries.length === 1 ? entries[0] : [];
    const valid =
      (key === 'likesCountOnly' && typeof value === 'boolean') ||
      (key === 'viewerNames' && typeof value === 'boolean') ||
      (key === 'cameraOnly' && typeof value === 'boolean') ||
      (key === 'language' && (value === 'uk' || value === 'en'));
    if (!valid) {
      throw new BadRequestException('invalid_settings');
    }
    const group = await this.owned(ownerUid, groupId);
    await this.groups.update(groupId, { settings: { ...group.settings, [key as string]: value } });
  }

  /** The group for its owner or one of its active members. */
  async getFor(subject: SessionSubject, groupId: string): Promise<Group> {
    const group = await this.groups.get(groupId);
    if (!group) {
      throw new NotFoundException();
    }
    if (subject.kind === 'organizer' && subject.id === group.ownerUid) {
      return group;
    }
    if (subject.kind === 'member' && subject.groupId === groupId) {
      const member = await this.members.get(groupId, subject.id);
      if (member?.status === 'active') {
        return group;
      }
    }
    throw new ForbiddenException();
  }

  /** The group if [ownerUid] owns it; throws otherwise. */
  async setPrizes(groupId: string, prizes: Prizes): Promise<void> {
    await this.groups.update(groupId, { prizes });
  }

  /** A member's display name, for what the member exports about themselves. */
  async memberName(groupId: string, memberId: string): Promise<string | undefined> {
    return (await this.members.get(groupId, memberId))?.displayName;
  }

  /** One-time links for named people; the links are shown once, only their hashes are kept. */
  async createPersonalLinks(
    ownerUid: string,
    groupId: string,
    rawNames: unknown,
  ): Promise<{ name: string; url: string }[]> {
    if (!Array.isArray(rawNames) || rawNames.length === 0 || rawNames.length > maxPersonalLinks) {
      throw new BadRequestException('invalid_names');
    }
    const names = rawNames.map((raw) => (typeof raw === 'string' ? raw.trim().replace(/\s+/g, ' ') : ''));
    if (names.some((name) => !name || name.length > maxMemberName)) {
      throw new UnprocessableEntityException('invalid_name');
    }
    await this.owned(ownerUid, groupId);
    const now = this.now();
    const made = names.map((name) => ({ name, secret: newToken() }));
    await this.groups.addPersonalInvites(
      groupId,
      made.map(({ name, secret }) => ({ codeHash: hashToken(secret), name, createdAt: now })),
    );
    return made.map(({ name, secret }) => ({ name, url: `${this.publicAppUrl}/j/${groupId}_${secret}` }));
  }

  async listPersonalLinks(ownerUid: string, groupId: string): Promise<{ name: string; used: boolean }[]> {
    await this.owned(ownerUid, groupId);
    return (await this.groups.listPersonalInvites(groupId))
      .sort((a, b) => a.createdAt.getTime() - b.createdAt.getTime() || a.name.localeCompare(b.name, 'uk'))
      .map((invite) => ({ name: invite.name, used: invite.usedBy !== undefined }));
  }

  async owned(ownerUid: string, groupId: string): Promise<Group> {
    const group = await this.groups.get(groupId);
    if (!group) {
      throw new NotFoundException();
    }
    if (group.ownerUid !== ownerUid) {
      throw new ForbiddenException();
    }
    return group;
  }

  private async addOrganizerAsMember(group: Group): Promise<void> {
    const organizer = await this.organizers.get(group.ownerUid);
    const displayName = (organizer?.displayName || organizer?.email.split('@')[0] || 'Organizer').trim().slice(0, 40);
    await this.members.createUnique({
      id: randomBytes(10).toString('hex'),
      groupId: group.id,
      displayName,
      nameKey: nameKeyOf(displayName),
      status: 'active',
      isOrganizer: true,
      organizerUid: group.ownerUid,
      createdAt: this.now(),
    });
  }

  private inviteUrl(token: string): string {
    return `${this.publicAppUrl}/j/${token}`;
  }
}
