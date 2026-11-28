import { ConflictException, ForbiddenException, Inject, Injectable, Optional } from '@nestjs/common';
import { SessionSubject } from '../data/models';
import {
  CELLS,
  CellRepository,
  MEMBERS,
  MemberRepository,
  SUBMISSIONS,
  SubmissionRepository,
} from '../data/repositories';
import { GroupsService } from '../groups/groups.service';
import { NOTIFICATION_SINK, NotificationSink } from '../notifications/notification-sink';
import { PhotosService } from '../photos/photos.service';

/**
 * "Nudge": a player reminds everyone who has not done today's task, without learning who they are.
 * One nudge a day per sender; the notification key keeps it to one a day per receiver.
 */
@Injectable()
export class NudgeService {
  constructor(
    private readonly groups: GroupsService,
    private readonly photos: PhotosService,
    @Inject(MEMBERS) private readonly members: MemberRepository,
    @Inject(SUBMISSIONS) private readonly submissions: SubmissionRepository,
    @Inject(CELLS) private readonly cells: CellRepository,
    @Optional() @Inject(NOTIFICATION_SINK) private readonly notifications?: NotificationSink,
  ) {}

  async nudge(subject: SessionSubject, groupId: string): Promise<{ nudged: number }> {
    const group = await this.groups.getFor(subject, groupId);
    const viewer = await this.photos.viewerOf(subject.kind, subject.id, group);
    if (!viewer.memberId) {
      throw new ForbiddenException('not_playing');
    }
    const open = (await this.cells.list(groupId)).filter((cell) => cell.state === 'open');
    if (open.length === 0) {
      throw new ConflictException('no_open_day');
    }
    const day = Math.max(...open.map((cell) => cell.dayIndex));
    const sender = await this.members.get(groupId, viewer.memberId);
    if (sender?.nudgedDay === day) {
      throw new ConflictException('nudge_used');
    }
    await this.members.update(groupId, viewer.memberId, { nudgedDay: day });
    const done = new Set(
      (await this.submissions.listDay(groupId, day)).filter((s) => s.status === 'visible').map((s) => s.memberId),
    );
    const waiting = (await this.members.list(groupId))
      .filter((m) => m.status === 'active' && m.id !== viewer.memberId && !done.has(m.id))
      .map((m) => m.id);
    await this.notifications?.nudge(groupId, day, waiting);
    return { nudged: waiting.length };
  }

  /** Whether the viewer already nudged on the latest open day. */
  async nudgedToday(memberId: string | undefined, groupId: string, currentDay: number | undefined): Promise<boolean> {
    if (!memberId || currentDay === undefined) {
      return false;
    }
    return (await this.members.get(groupId, memberId))?.nudgedDay === currentDay;
  }
}
