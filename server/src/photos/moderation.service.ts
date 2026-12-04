import {
  ForbiddenException,
  Inject,
  Injectable,
  NotFoundException,
  Optional,
  UnprocessableEntityException,
} from '@nestjs/common';
import { CLOCK } from '../auth/session.service';
import { Complaint, ComplaintReason, Report, SessionSubject } from '../data/models';
import {
  CELLS,
  CellRepository,
  COMMENTS,
  CommentRepository,
  COMPLAINTS,
  ComplaintRepository,
  MEMBERS,
  MemberRepository,
  REPORTS,
  ReportRepository,
  SUBMISSIONS,
  SubmissionRepository,
} from '../data/repositories';
import { NOTIFICATION_SINK, NotificationSink } from '../notifications/notification-sink';
import { GroupsService } from '../groups/groups.service';
import { PHOTO_EVENTS, PhotoEvents } from './photo-events';
import { PhotosService } from './photos.service';

export interface ComplaintView {
  dayIndex: number;
  memberId: string;
  displayName: string;
  reasons: Record<ComplaintReason, number>;
  complainers: { memberId: string; displayName: string }[];
  firstAt: string;
  hidden: boolean;
}

/** A reported comment, with its text so the organizer can judge it without opening the photo. */
export interface CommentReportView {
  commentId: string;
  dayIndex: number;
  photoAuthorId: string;
  memberId: string;
  displayName: string;
  text: string;
  reasons: Record<ComplaintReason, number>;
  reporters: { memberId: string; displayName: string }[];
  firstAt: string;
}

/** A member someone blocked. */
export interface MemberReportView {
  memberId: string;
  displayName: string;
  reporters: { memberId: string; displayName: string }[];
  firstAt: string;
}

const reasons: ComplaintReason[] = ['inappropriate', 'not_task', 'other'];

const countReasons = (list: { reason: ComplaintReason }[]) =>
  Object.fromEntries(reasons.map((r) => [r, list.filter((c) => c.reason === r).length])) as Record<
    ComplaintReason,
    number
  >;

function byKey<T>(list: T[], key: (item: T) => string): T[][] {
  const groups = new Map<string, T[]>();
  for (const item of list) {
    groups.set(key(item), [...(groups.get(key(item)) ?? []), item]);
  }
  return [...groups.values()];
}

const earliest = (list: Report[]): Report => list.reduce((a, b) => (a.createdAt <= b.createdAt ? a : b));

/** Complaints and hiding: the owner decides, members only raise a hand. */
@Injectable()
export class ModerationService {
  constructor(
    private readonly groupsService: GroupsService,
    private readonly photos: PhotosService,
    @Inject(CELLS) private readonly cells: CellRepository,
    @Inject(MEMBERS) private readonly members: MemberRepository,
    @Inject(SUBMISSIONS) private readonly submissions: SubmissionRepository,
    @Inject(COMPLAINTS) private readonly complaints: ComplaintRepository,
    @Inject(PHOTO_EVENTS) private readonly events: PhotoEvents,
    @Inject(CLOCK) private readonly clock: () => Date,
    @Optional() @Inject(NOTIFICATION_SINK) private readonly notifications?: NotificationSink,
    @Optional() @Inject(REPORTS) private readonly reports?: ReportRepository,
    @Optional() @Inject(COMMENTS) private readonly comments?: CommentRepository,
  ) {}

  /** A member complains about a photo they can see in full; a repeat is accepted and ignored. */
  async complain(
    subject: SessionSubject,
    groupId: string,
    day: number,
    authorId: string,
    reason: unknown,
  ): Promise<void> {
    const chosen = reason === undefined ? 'other' : reason;
    if (!reasons.includes(chosen as ComplaintReason)) {
      throw new UnprocessableEntityException('invalid_reason');
    }
    const group = await this.groupsService.getFor(subject, groupId);
    const cell = await this.cells.get(groupId, day);
    const sub = cell ? await this.submissions.get(groupId, day, authorId) : undefined;
    if (!cell || !sub) {
      throw new NotFoundException('no_submission');
    }
    const { viewer, access } = await this.photos.accessFor(subject.kind, subject.id, group, cell, sub, this.clock());
    if (!viewer.memberId) {
      throw new ForbiddenException('not_playing');
    }
    if (viewer.memberId === authorId) {
      throw new UnprocessableEntityException('own_photo');
    }
    if (access.image !== 'full') {
      throw new ForbiddenException('not_visible');
    }
    const complaint: Complaint = {
      id: `${String(day).padStart(2, '0')}_${authorId}_${viewer.memberId}`,
      groupId,
      dayIndex: day,
      authorMemberId: authorId,
      complainerMemberId: viewer.memberId,
      reason: chosen as ComplaintReason,
      status: 'open',
      createdAt: this.clock(),
    };
    if (await this.complaints.add(complaint)) {
      this.events.toOwner(groupId, 'complaint.created', { dayIndex: day, memberId: authorId });
      await this.notifications?.complaint(groupId, day, authorId);
    }
  }

  /** `items` stays photos only: builds before comment reports read nothing else. */
  async list(
    ownerUid: string,
    groupId: string,
  ): Promise<{ items: ComplaintView[]; comments: CommentReportView[]; members: MemberReportView[] }> {
    await this.groupsService.owned(ownerUid, groupId);
    const [open, members] = await Promise.all([this.complaints.listOpen(groupId), this.members.list(groupId)]);
    const names = new Map(members.map((member) => [member.id, member.displayName]));
    const byPhoto = new Map<string, Complaint[]>();
    for (const complaint of open) {
      const key = `${complaint.dayIndex}/${complaint.authorMemberId}`;
      byPhoto.set(key, [...(byPhoto.get(key) ?? []), complaint]);
    }
    const items: ComplaintView[] = [];
    for (const group of byPhoto.values()) {
      const first = group.reduce((a, b) => (a.createdAt <= b.createdAt ? a : b));
      const sub = await this.submissions.get(groupId, first.dayIndex, first.authorMemberId);
      items.push({
        dayIndex: first.dayIndex,
        memberId: first.authorMemberId,
        displayName: names.get(first.authorMemberId) ?? '',
        reasons: Object.fromEntries(reasons.map((r) => [r, group.filter((c) => c.reason === r).length])) as Record<
          ComplaintReason,
          number
        >,
        complainers: group.map((c) => ({
          memberId: c.complainerMemberId,
          displayName: names.get(c.complainerMemberId) ?? '',
        })),
        firstAt: first.createdAt.toISOString(),
        hidden: sub?.status === 'hidden',
      });
    }
    const others = await this.otherReports(groupId, names);
    return { items: items.sort((a, b) => a.firstAt.localeCompare(b.firstAt)), ...others };
  }

  async dismissComment(ownerUid: string, groupId: string, commentId: string): Promise<void> {
    await this.groupsService.owned(ownerUid, groupId);
    await this.reports?.resolveComment(groupId, commentId, this.clock());
  }

  async dismissMember(ownerUid: string, groupId: string, memberId: string): Promise<void> {
    await this.groupsService.owned(ownerUid, groupId);
    await this.reports?.resolveMember(groupId, memberId, this.clock());
  }

  private async otherReports(
    groupId: string,
    names: ReadonlyMap<string, string>,
  ): Promise<{ comments: CommentReportView[]; members: MemberReportView[] }> {
    const open = (await this.reports?.listOpen(groupId)) ?? [];
    const reporters = (list: Report[]) =>
      list.map((r) => ({ memberId: r.reporterMemberId, displayName: names.get(r.reporterMemberId) ?? '' }));
    const comments: CommentReportView[] = [];
    for (const list of byKey(
      open.filter((r) => r.target === 'comment'),
      (r) => r.commentId ?? '',
    )) {
      const first = earliest(list);
      const comment = first.commentId ? await this.comments?.get(groupId, first.commentId) : undefined;
      // The comment went with its photo or its writer; nothing is left to judge.
      if (!comment) {
        continue;
      }
      comments.push({
        commentId: comment.id,
        dayIndex: comment.dayIndex,
        photoAuthorId: comment.authorMemberId,
        memberId: comment.memberId,
        displayName: names.get(comment.memberId) ?? '',
        text: comment.text,
        reasons: countReasons(list),
        reporters: reporters(list),
        firstAt: first.createdAt.toISOString(),
      });
    }
    const members = byKey(
      open.filter((r) => r.target === 'member'),
      (r) => r.targetMemberId,
    ).map((list) => {
      const first = earliest(list);
      return {
        memberId: first.targetMemberId,
        displayName: names.get(first.targetMemberId) ?? '',
        reporters: reporters(list),
        firstAt: first.createdAt.toISOString(),
      };
    });
    const oldestFirst = (a: { firstAt: string }, b: { firstAt: string }) => a.firstAt.localeCompare(b.firstAt);
    return { comments: comments.sort(oldestFirst), members: members.sort(oldestFirst) };
  }

  /** Hiding closes the photo's complaints; restoring does not reopen them and never unblurs anything. */
  async setHidden(ownerUid: string, groupId: string, day: number, authorId: string, hidden: boolean): Promise<void> {
    await this.groupsService.owned(ownerUid, groupId);
    const now = this.clock();
    if (!(await this.submissions.setStatus(groupId, day, authorId, hidden ? 'hidden' : 'visible', now))) {
      throw new NotFoundException('no_submission');
    }
    if (hidden) {
      await this.complaints.resolve(groupId, day, authorId, now);
    }
    this.events.toGroup(groupId, hidden ? 'submission.hidden' : 'submission.restored', {
      dayIndex: day,
      memberId: authorId,
    });
  }

  async dismiss(ownerUid: string, groupId: string, day: number, authorId: string): Promise<void> {
    await this.groupsService.owned(ownerUid, groupId);
    await this.complaints.resolve(groupId, day, authorId, this.clock());
  }
}
