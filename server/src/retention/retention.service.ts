import { groupTag, logEvent } from '../common/observability';
import { ConflictException, Inject, Injectable, Logger, Optional } from '@nestjs/common';
import { CLOCK, SessionService } from '../auth/session.service';
import { Group } from '../data/models';
import {
  CELLS,
  CellRepository,
  GROUPS,
  GroupRepository,
  MEMBERS,
  MemberRepository,
  NOTIFICATIONS,
  NotificationRepository,
  ORGANIZERS,
  OrganizerRepository,
  SANTA,
  SantaRepository,
} from '../data/repositories';
import { FinalService } from '../final/final.service';
import { FirebaseService } from '../firebase/firebase.service';
import { RealtimeGameEvents } from '../game/game-events';
import { GroupsService } from '../groups/groups.service';
import { AccountRelease } from '../members/account-release';
import { MEMBER_EVENTS, MemberEvents } from '../members/members.service';
import { organizerKey } from '../notifications/notification-kinds';
import { NotificationSources } from '../notifications/notification-sources';
import { PhotosService } from '../photos/photos.service';
import { PushService } from '../shared/push';
import { announcedEraseAt, deletionGraceMs, eraseAt, lastWarningAt, nextRetentionCheck, warningAt } from './retention';

/**
 * Erases groups: on the organizer's request after a day to change their mind, on the
 * organizer's account deletion, and 30 days after a game ends. One path for all three.
 */
@Injectable()
export class RetentionService {
  private readonly log = new Logger(RetentionService.name);

  constructor(
    @Inject(GROUPS) private readonly groups: GroupRepository,
    @Inject(MEMBERS) private readonly members: MemberRepository,
    @Inject(CELLS) private readonly cells: CellRepository,
    @Inject(ORGANIZERS) private readonly organizers: OrganizerRepository,
    @Inject(NOTIFICATIONS) private readonly notifications: NotificationRepository,
    @Inject(CLOCK) private readonly clock: () => Date,
    @Inject(MEMBER_EVENTS) private readonly memberEvents: MemberEvents,
    private readonly groupsService: GroupsService,
    private readonly sessions: SessionService,
    private readonly photos: PhotosService,
    private readonly events: RealtimeGameEvents,
    private readonly sources: NotificationSources,
    private readonly firebase: FirebaseService,
    @Optional() private readonly push?: PushService,
    @Optional() private readonly finals?: FinalService,
    @Optional() @Inject(SANTA) private readonly santa?: SantaRepository,
    @Optional() private readonly accounts?: AccountRelease,
  ) {}

  /** Starts the grace period; asking again keeps the first deadline. */
  async requestDeletion(ownerUid: string, groupId: string): Promise<{ executeAt: Date }> {
    const group = await this.groupsService.owned(ownerUid, groupId);
    if (group.deletion) {
      return { executeAt: group.deletion.executeAt };
    }
    const requestedAt = this.clock();
    const executeAt = new Date(requestedAt.getTime() + deletionGraceMs);
    await this.groups.update(groupId, { deletion: { requestedAt, executeAt } });
    this.events.publish(groupId, 'group.deletion', { executeAt: executeAt.toISOString() });
    return { executeAt };
  }

  async cancelDeletion(ownerUid: string, groupId: string): Promise<void> {
    const group = await this.groupsService.owned(ownerUid, groupId);
    if (!group.deletion) {
      throw new ConflictException('deletion_not_requested');
    }
    await this.groups.update(groupId, { deletion: undefined });
    this.events.publish(groupId, 'group.deletion', { executeAt: null });
  }

  /** Erases the organizer's sign-in account and every group they own, now. */
  async deleteAccount(ownerUid: string): Promise<void> {
    for (const group of await this.groups.listByOwner(ownerUid)) {
      await this.purge(group.id);
    }
    await this.firebase.deleteUser(ownerUid);
    await this.organizers.delete(ownerUid);
    await this.push?.removeAllOf(`o:${ownerUid}`);
    await this.sessions.eraseSubject(ownerUid);
  }

  /** Erases the group completely; safe to repeat after a failure, the group record goes last. */
  async purge(groupId: string): Promise<void> {
    const group = await this.groups.get(groupId);
    if (!group) {
      return;
    }
    // Numbers only, for the organizer's next report; a failure here must not keep the data.
    await this.finals?.rememberGame(group).catch((error: unknown) => {
      this.log.warn(`game summary not kept: ${error instanceof Error ? error.name : 'unknown'}`);
    });
    this.events.publish(groupId, 'group.deleted', {});
    const members = await this.members.list(groupId);
    for (const member of members) {
      await this.photos.deleteMemberData(groupId, member.id);
      await this.push?.removeAllOf(`m:${member.id}`);
      await this.sessions.eraseSubject(member.id);
      this.memberEvents.removed(groupId, member.id);
    }
    await this.notifications.deleteInvolving(groupId, organizerKey(group.ownerUid));
    await this.photos.deleteGroupFiles(groupId);
    await this.santa?.deleteAll(groupId);
    await this.members.deleteAll(groupId);
    await this.cells.replaceAll(groupId, []);
    await this.groups.delete(groupId);
    await this.forgetAsNextGame(group);
    // After the members are gone, so the query no longer finds this group's links.
    for (const member of members) {
      await this.accounts?.release(member.account?.uid);
    }
  }

  private async forgetAsNextGame(group: Group): Promise<void> {
    const old = group.repeatOf ? await this.groups.get(group.repeatOf) : undefined;
    if (old?.nextGame?.groupId === group.id) {
      await this.groups.update(old.id, { nextGame: undefined });
    }
  }

  /** Called by the Scheduler tick: runs due deletions and sends the retention warnings. */
  async run(now: Date): Promise<number> {
    let erased = 0;
    for (const group of await this.groups.listDeletionDue(now)) {
      erased += await this.guarded(group, () => this.purge(group.id));
    }
    for (const group of await this.groups.listRetentionDue(now)) {
      if (group.deletion) {
        continue;
      }
      erased += await this.guarded(group, () => this.retain(group, now));
    }
    return erased;
  }

  /** A warning is marked sent only after it was recorded, so a failed one is retried and holds the erase back. */
  private async retain(group: Group, now: Date): Promise<number> {
    const erase = eraseAt(group);
    if (erase && now.getTime() >= erase.getTime()) {
      await this.purge(group.id);
      return 1;
    }
    const sent = group.retention ?? {};
    const due = (at: Date | undefined) => at !== undefined && now.getTime() >= at.getTime();
    if (!sent.reminded7 && due(warningAt(group, 7))) {
      await this.sources.retentionWarning(group.id, 7);
      return this.announce(group, { reminded7: now });
    }
    if (sent.reminded7 && !sent.reminded1 && due(lastWarningAt(group))) {
      await this.sources.retentionWarning(group.id, 1);
      return this.announce(group, { reminded7: sent.reminded7, reminded1: now });
    }
    await this.groups.update(group.id, { retentionCheckAt: nextRetentionCheck(group) });
    return 0;
  }

  /** Records a sent warning, sets the next check and tells every open screen of the group the erase date. */
  private async announce(group: Group, retention: NonNullable<Group['retention']>): Promise<number> {
    const warned = { ...group, retention };
    await this.groups.update(group.id, { retention, retentionCheckAt: nextRetentionCheck(warned) });
    const at = announcedEraseAt(warned);
    this.events.publish(group.id, 'group.retention', { autoEraseAt: at?.toISOString() ?? null });
    return 0;
  }

  /** One broken group must not stop the others. */
  private async guarded(group: Group, action: () => Promise<number | void>): Promise<number> {
    try {
      return (await action()) ?? 1;
    } catch (error) {
      this.log.error(
        `retention failed for group ${groupTag(group.id)}`,
        error instanceof Error ? error.stack : String(error),
      );
      logEvent('ERROR', 'retention_failed', { group: groupTag(group.id) });
      return 0;
    }
  }
}
