import { randomBytes } from 'node:crypto';
import { Inject, Injectable, Logger, Optional } from '@nestjs/common';
import { Member, Notification } from '../data/models';
import {
  GROUPS,
  GroupRepository,
  LIKES,
  LikeRepository,
  MEMBERS,
  MemberRepository,
  NOTIFICATIONS,
  NotificationRepository,
} from '../data/repositories';
import { CHAT_ANNOUNCER, ChatAnnouncer } from './chat-announcer';
import { organizerKey } from './notification-kinds';
import { NotificationSink } from './notification-sink';
import { NewNotification, NotificationsService } from './notifications.service';

/** Delivers a recorded entry outside the app; set by PushNotifier. */
export interface NotificationDelivery {
  deliver(groupId: string, entry: Notification): Promise<void>;
}

export const NOTIFICATION_DELIVERY = Symbol('NotificationDelivery');

/**
 * Turns game events into bell entries for the right people. A failure here is logged
 * without data and never reaches the game action that caused it.
 */
@Injectable()
export class NotificationSources implements NotificationSink {
  private readonly log = new Logger(NotificationSources.name);

  constructor(
    private readonly notifications: NotificationsService,
    @Inject(MEMBERS) private readonly members: MemberRepository,
    @Inject(GROUPS) private readonly groups: GroupRepository,
    @Inject(LIKES) private readonly likesRepo: LikeRepository,
    @Inject(NOTIFICATIONS) private readonly stored: NotificationRepository,
    @Optional() @Inject(NOTIFICATION_DELIVERY) private readonly delivery?: NotificationDelivery,
    @Optional() @Inject(CHAT_ANNOUNCER) private readonly chat?: ChatAnnouncer,
  ) {}

  async dayOpened(groupId: string, dayIndex: number): Promise<void> {
    await this.toPlayers(groupId, { kind: 'day_opened', key: `day_${dayIndex}`, dayIndex });
    await this.chat?.dayOpened(groupId, dayIndex);
  }

  async photosRevealed(groupId: string, dayIndex: number): Promise<void> {
    await this.toPlayers(groupId, { kind: 'photos_revealed', key: `reveal_${dayIndex}`, dayIndex });
    await this.chat?.photosRevealed(groupId, dayIndex);
  }

  myTurn(groupId: string, dayIndex: number, memberId: string): Promise<void> {
    return this.safely(async () => {
      await this.record({ groupId, memberId, kind: 'my_turn', key: `turn_${dayIndex}`, dayIndex });
    });
  }

  comment(
    groupId: string,
    dayIndex: number,
    photoAuthorId: string,
    commenterId: string,
    commentId: string,
  ): Promise<void> {
    return this.safely(async () => {
      if (photoAuthorId === commenterId) {
        return;
      }
      const author = await this.members.get(groupId, photoAuthorId);
      if (author?.status !== 'active' || author.blockedMemberIds?.includes(commenterId)) {
        return;
      }
      await this.record({
        groupId,
        memberId: photoAuthorId,
        kind: 'comment',
        key: `comment_${commentId}`,
        dayIndex,
        actorMemberId: commenterId,
      });
    });
  }

  likes(groupId: string, dayIndex: number, photoAuthorId: string): Promise<void> {
    return this.safely(async () => {
      const [likes, members] = await Promise.all([
        this.likesRepo.listByDay(groupId, dayIndex),
        this.members.list(groupId),
      ]);
      const active = new Set(members.filter((m) => m.status === 'active').map((m) => m.id));
      if (!active.has(photoAuthorId)) {
        return;
      }
      const blocked = new Set(members.find((m) => m.id === photoAuthorId)?.blockedMemberIds ?? []);
      const likers = new Set(
        likes
          .filter((l) => l.authorMemberId === photoAuthorId && l.likerMemberId !== photoAuthorId)
          .filter((l) => active.has(l.likerMemberId) && !blocked.has(l.likerMemberId))
          .map((l) => l.likerMemberId),
      );
      const key = `likes_${dayIndex}`;
      const known = await this.stored.get(groupId, `${photoAuthorId}_${key}`);
      if (likers.size === 0 || likers.size <= (known?.count ?? 0)) {
        return;
      }
      await this.record({
        groupId,
        memberId: photoAuthorId,
        kind: 'likes',
        key,
        dayIndex,
        count: likers.size,
        upsert: true,
      });
    });
  }

  async reminder(groupId: string, dayIndex: number, memberId: string): Promise<boolean> {
    let made = false;
    await this.safely(async () => {
      made = await this.record({ groupId, memberId, kind: 'reminder', key: `reminder_${dayIndex}`, dayIndex });
    });
    return made;
  }

  pendingMember(groupId: string, memberId: string): Promise<void> {
    return this.toOrganizer(groupId, { kind: 'pending_member', key: `pending_${memberId}`, actorMemberId: memberId });
  }

  complaint(groupId: string, dayIndex: number, photoAuthorId: string): Promise<void> {
    return this.toOrganizer(groupId, {
      kind: 'complaint',
      key: `complaint_${dayIndex}_${photoAuthorId}`,
      dayIndex,
      actorMemberId: photoAuthorId,
    });
  }

  report(groupId: string, reportId: string, targetMemberId: string, openedAt: Date): Promise<void> {
    // A report reopened after a dismissal keeps its id; the time makes the bell entry new.
    return this.toOrganizer(groupId, {
      kind: 'complaint',
      key: `report_${reportId}_${openedAt.getTime()}`,
      actorMemberId: targetMemberId,
    });
  }

  /**
   * Warns the organizer that the group's data will be erased in [daysLeft] days. Unlike the other
   * sources it throws when the bell entry was not stored: the erase waits for a recorded warning.
   * Repeating it is safe, the entry is stored once.
   */
  async retentionWarning(groupId: string, daysLeft: number): Promise<void> {
    const group = await this.groups.get(groupId);
    if (!group) {
      return;
    }
    const entry = await this.notifications.record({
      groupId,
      memberId: organizerKey(group.ownerUid),
      owner: true,
      kind: 'retention_warning',
      key: `retention_${daysLeft}`,
      count: daysLeft,
    });
    if (entry) {
      await this.safely(async () => {
        await this.delivery?.deliver(groupId, entry);
      });
      await this.chat?.retentionWarning(groupId, daysLeft);
    }
  }

  nudge(groupId: string, dayIndex: number, memberIds: string[]): Promise<void> {
    return this.safely(async () => {
      for (const memberId of memberIds) {
        await this.record({ groupId, memberId, kind: 'nudge', key: `nudge_${dayIndex}`, dayIndex });
      }
    });
  }

  santaDrawn(groupId: string, memberIds: string[]): Promise<void> {
    return this.safely(async () => {
      for (const memberId of memberIds) {
        await this.record({ groupId, memberId, kind: 'santa_drawn', key: 'santa_drawn' });
      }
    });
  }

  santaHint(groupId: string, receiverId: string, index: number): Promise<void> {
    // The giver stays anonymous: no actor, and nothing of theirs in the key, which becomes the entry's id.
    // Every hint is its own action, so a random suffix loses no deduplication.
    return this.safely(async () => {
      const key = `santa_hint_${index}_${randomBytes(8).toString('hex')}`;
      await this.record({ groupId, memberId: receiverId, kind: 'santa_hint', key });
    });
  }

  async newGame(
    groupId: string,
    nextGroupId: string,
    memberIds: string[],
    name: string,
    inviteUrl: string,
  ): Promise<void> {
    await this.safely(async () => {
      for (const memberId of memberIds) {
        await this.record({ groupId, memberId, kind: 'new_game', key: `new_game_${nextGroupId}` });
      }
    });
    await this.chat?.newGame(groupId, name, inviteUrl);
  }

  santaTooFew(groupId: string, at: Date): Promise<void> {
    return this.safely(async () => {
      const group = await this.groups.get(groupId);
      if (group) {
        await this.record({
          groupId,
          memberId: organizerKey(group.ownerUid),
          owner: true,
          kind: 'santa_too_few',
          key: `santa_too_few_${at.getTime()}`,
        });
      }
    });
  }

  santaCancelled(groupId: string, memberIds: string[], drawnAt: Date): Promise<void> {
    return this.safely(async () => {
      const group = await this.groups.get(groupId);
      if (!group) {
        return;
      }
      // Keyed by the draw, so two removals racing to cancel the same draw make one entry.
      const key = `santa_cancelled_${drawnAt.getTime()}`;
      const members = await this.members.list(groupId);
      const playingOrganizer = members.find((m) => m.organizerUid === group.ownerUid)?.id;
      for (const memberId of memberIds.filter((id) => id !== playingOrganizer)) {
        await this.record({ groupId, memberId, kind: 'santa_cancelled', key });
      }
      await this.record({ groupId, memberId: organizerKey(group.ownerUid), owner: true, kind: 'santa_cancelled', key });
    });
  }

  private toPlayers(groupId: string, entry: Omit<NewNotification, 'groupId' | 'memberId'>): Promise<void> {
    return this.safely(async () => {
      const players: Member[] = (await this.members.list(groupId)).filter((m) => m.status === 'active');
      for (const player of players) {
        await this.record({ ...entry, groupId, memberId: player.id });
      }
    });
  }

  private toOrganizer(groupId: string, entry: Omit<NewNotification, 'groupId' | 'memberId'>): Promise<void> {
    return this.safely(async () => {
      const group = await this.groups.get(groupId);
      if (group) {
        await this.record({ ...entry, groupId, memberId: organizerKey(group.ownerUid), owner: true });
      }
    });
  }

  private async record(input: NewNotification): Promise<boolean> {
    const entry = await this.notifications.record(input);
    if (entry && this.delivery) {
      await this.delivery.deliver(input.groupId, entry);
    }
    return entry !== undefined;
  }

  private async isActive(groupId: string, memberId: string): Promise<boolean> {
    return (await this.members.get(groupId, memberId))?.status === 'active';
  }

  private async safely(action: () => Promise<void>): Promise<void> {
    try {
      await action();
    } catch (error) {
      this.log.warn(`notification not recorded: ${error instanceof Error ? error.name : 'unknown'}`);
    }
  }
}
