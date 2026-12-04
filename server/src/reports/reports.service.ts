import {
  ForbiddenException,
  Inject,
  Injectable,
  NotFoundException,
  Optional,
  UnprocessableEntityException,
} from '@nestjs/common';
import { CLOCK } from '../auth/session.service';
import { CommentsService } from '../comments/comments.service';
import { ComplaintReason, Report, SessionSubject } from '../data/models';
import { MEMBERS, MemberRepository, REPORTS, ReportRepository } from '../data/repositories';
import { GroupsService } from '../groups/groups.service';
import { NOTIFICATION_SINK, NotificationSink } from '../notifications/notification-sink';
import { PHOTO_EVENTS, PhotoEvents } from '../photos/photo-events';
import { PhotosService } from '../photos/photos.service';

const reasons: ComplaintReason[] = ['inappropriate', 'not_task', 'other'];

/** Reports about comments and blocks between members: members raise a hand, the organizer decides. */
@Injectable()
export class ReportsService {
  constructor(
    private readonly groups: GroupsService,
    private readonly photos: PhotosService,
    private readonly comments: CommentsService,
    @Inject(MEMBERS) private readonly members: MemberRepository,
    @Inject(REPORTS) private readonly reports: ReportRepository,
    @Inject(PHOTO_EVENTS) private readonly events: PhotoEvents,
    @Inject(CLOCK) private readonly clock: () => Date,
    @Optional() @Inject(NOTIFICATION_SINK) private readonly notifications?: NotificationSink,
  ) {}

  /** A member reports a comment under a photo they see in full; a repeat is accepted and ignored. */
  async reportComment(
    subject: SessionSubject,
    groupId: string,
    dayIndex: number,
    photoAuthorId: string,
    commentId: string,
    reason: unknown,
  ): Promise<void> {
    const chosen = reason === undefined ? 'other' : reason;
    if (!reasons.includes(chosen as ComplaintReason)) {
      throw new UnprocessableEntityException('invalid_reason');
    }
    const { comment, viewerMemberId } = await this.comments.visibleComment(
      subject,
      groupId,
      dayIndex,
      photoAuthorId,
      commentId,
    );
    if (!viewerMemberId) {
      throw new ForbiddenException('not_playing');
    }
    if (comment.memberId === viewerMemberId) {
      throw new UnprocessableEntityException('own_comment');
    }
    await this.file({
      id: `c_${commentId}_${viewerMemberId}`,
      groupId,
      target: 'comment',
      targetMemberId: comment.memberId,
      reporterMemberId: viewerMemberId,
      commentId,
      dayIndex,
      photoAuthorId,
      reason: chosen as ComplaintReason,
      status: 'open',
      createdAt: this.clock(),
    });
  }

  /** Hides the member's photos and comments from the blocker and tells the organizer, once while open. */
  async block(subject: SessionSubject, groupId: string, blockedId: string): Promise<void> {
    const blocker = await this.blocker(subject, groupId);
    if (blocker.id === blockedId) {
      throw new UnprocessableEntityException('own_member');
    }
    if ((await this.members.get(groupId, blockedId))?.status !== 'active') {
      throw new NotFoundException('no_member');
    }
    const current = blocker.blockedMemberIds ?? [];
    // A repeated block must not reopen a report the organizer already dismissed.
    if (current.includes(blockedId)) {
      return;
    }
    await this.members.update(groupId, blocker.id, { blockedMemberIds: [...current, blockedId] });
    await this.file({
      id: `m_${blockedId}_${blocker.id}`,
      groupId,
      target: 'member',
      targetMemberId: blockedId,
      reporterMemberId: blocker.id,
      reason: 'other',
      status: 'open',
      createdAt: this.clock(),
    });
  }

  async unblock(subject: SessionSubject, groupId: string, blockedId: string): Promise<void> {
    const blocker = await this.blocker(subject, groupId);
    const current = blocker.blockedMemberIds ?? [];
    if (current.includes(blockedId)) {
      await this.members.update(groupId, blocker.id, { blockedMemberIds: current.filter((id) => id !== blockedId) });
    }
  }

  async blocked(subject: SessionSubject, groupId: string): Promise<{ memberIds: string[] }> {
    return { memberIds: (await this.blocker(subject, groupId)).blockedMemberIds ?? [] };
  }

  private async blocker(subject: SessionSubject, groupId: string) {
    const group = await this.groups.getFor(subject, groupId);
    const viewer = await this.photos.viewerOf(subject.kind, subject.id, group);
    const member = viewer.memberId ? await this.members.get(groupId, viewer.memberId) : undefined;
    if (!member) {
      throw new ForbiddenException('not_playing');
    }
    return member;
  }

  private async file(report: Report): Promise<void> {
    if (await this.reports.add(report)) {
      this.events.toOwner(report.groupId, 'complaint.created', { memberId: report.targetMemberId });
      await this.notifications?.report(report.groupId, report.id, report.targetMemberId, report.createdAt);
    }
  }
}
