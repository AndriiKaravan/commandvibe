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
  UnsupportedMediaTypeException,
} from '@nestjs/common';
import { randomBytes } from 'node:crypto';
import { CLOCK } from '../auth/session.service';
import { Cell, Group, Like, Member, SessionSubject, SubjectKind, Submission, UploadSource } from '../data/models';
import {
  CELLS,
  CellRepository,
  COMMENTS,
  COMPLAINTS,
  CommentRepository,
  NOTIFICATIONS,
  REPORTS,
  ReportRepository,
  NotificationRepository,
  ComplaintRepository,
  LIKES,
  LikeRepository,
  GROUPS,
  GroupRepository,
  MEMBERS,
  MemberRepository,
  SUBMISSIONS,
  SubmissionRepository,
} from '../data/repositories';
import { GameEngine } from '../game/game-engine';
import { revealAt } from '../game/game-time';
import { openedDayCount } from '../game/opened-days';
import { taskView, taskVisibleToPlayers } from '../game/views';
import { GroupsService } from '../groups/groups.service';
import { normalizeCaption } from './caption';
import { takenAtOf } from './exif-time';
import { processPhoto } from './image-pipeline';
import { PhotoRejected } from './image-type';
import { PhotoAccess, PhotoViewer, ViewerRelation, decidePhotoAccess } from './photo-access';
import { PHOTO_EVENTS, PhotoEvents } from './photo-events';
import { PHOTO_STORE, PhotoStore, finalVideoPath, photoPaths } from './photo-store';
import { PHOTO_URL_SIGNER } from './photo-url.token';
import { PhotoUrlSigner } from './photo-url';
import { Semaphore } from './upload-gate';
import { DaySubmissionsView, FeedEntry, LikeInfo, RoomPhoto, SubmissionView } from './views';

export interface SubmitOptions {
  mode: 'create' | 'replace';
  source?: string;
  /** Version being replaced; required for `replace`. */
  replaces?: string;
  /** A caption sent with the photo; absent, a replacement keeps the caption it had. */
  caption?: { text: string | undefined };
}

interface Viewer {
  relation: ViewerRelation;
  memberId?: string;
  /** Members this viewer blocked: their photos and comments are left out for this viewer only. */
  blocked?: ReadonlySet<string>;
}

const blocksOf = (member: Member | undefined): { blocked?: ReadonlySet<string> } =>
  member?.blockedMemberIds?.length ? { blocked: new Set(member.blockedMemberIds) } : {};

const uploadSlots = 8;
const processingSlots = 2;
const processingQueue = 6;

@Injectable()
export class PhotosService {
  private readonly logger = new Logger(PhotosService.name);
  private readonly uploads = new Semaphore(uploadSlots, 0);
  private readonly processing = new Semaphore(processingSlots, processingQueue);

  constructor(
    private readonly groupsService: GroupsService,
    private readonly engine: GameEngine,
    @Inject(GROUPS) private readonly groups: GroupRepository,
    @Inject(CELLS) private readonly cells: CellRepository,
    @Inject(MEMBERS) private readonly members: MemberRepository,
    @Inject(SUBMISSIONS) private readonly submissions: SubmissionRepository,
    @Inject(COMPLAINTS) private readonly complaints: ComplaintRepository,
    @Inject(LIKES) private readonly likes: LikeRepository,
    @Inject(COMMENTS) private readonly comments: CommentRepository,
    @Inject(PHOTO_STORE) private readonly store: PhotoStore,
    @Inject(PHOTO_EVENTS) private readonly events: PhotoEvents,
    @Inject(PHOTO_URL_SIGNER) private readonly signer: PhotoUrlSigner,
    @Inject(CLOCK) private readonly clock: () => Date,
    @Optional() @Inject(NOTIFICATIONS) private readonly notificationList?: NotificationRepository,
    @Optional() @Inject(REPORTS) private readonly reports?: ReportRepository,
  ) {}

  /** The day's photos as this viewer may see them. */
  async list(subject: SessionSubject, groupId: string, day: number): Promise<DaySubmissionsView> {
    const now = this.clock();
    const group = await this.groupsService.getFor(subject, groupId);
    const cell = await this.dayCell(group, day);
    const viewer = await this.viewerOf(subject.kind, subject.id, group);
    const reveal = revealAt(cell.opensAt, group.timezone);
    const revealed = now.getTime() >= reveal.getTime();
    const [stored, members, complaints, allLikes, commentCounts] = await Promise.all([
      this.submissions.listDay(groupId, day),
      this.members.list(groupId),
      this.complaints.listOpen(groupId),
      this.likes.listByDay(groupId, day),
      this.comments.countsByGroup(groupId, viewer.blocked),
    ]);
    const names = new Map(members.map((member) => [member.id, member]));
    const open = (authorId: string): number =>
      complaints.filter((c) => c.dayIndex === day && c.authorMemberId === authorId).length;
    const own = viewer.memberId ? stored.find((s) => s.memberId === viewer.memberId) : undefined;
    const ownVisible = own?.status === 'visible';
    let mine: SubmissionView | undefined;
    const items: SubmissionView[] = [];
    let total = 0;
    for (const sub of [...stored].sort((a, b) => a.submittedAt.getTime() - b.submittedAt.getTime())) {
      const author = names.get(sub.memberId);
      const authorActive = author?.status === 'active';
      if (sub.status === 'visible' && authorActive) {
        total++;
      }
      const access = this.decide(viewer, ownVisible, sub, authorActive, open(sub.memberId), revealed);
      if (!access.listed || viewer.blocked?.has(sub.memberId)) {
        continue;
      }
      const social = {
        likes: this.likeInfo(
          allLikes,
          sub,
          access.image === 'full',
          viewer.memberId,
          names,
          group.settings.likesCountOnly,
        ),
        commentCount: access.image === 'full' ? (commentCounts.get(`${day}/${sub.memberId}`) ?? 0) : 0,
      };
      const view = this.toView(sub, author, access, social, subject, viewer, open(sub.memberId), now, {
        members: names,
        names: group.settings.viewerNames !== false,
      });
      if (sub.memberId === viewer.memberId) {
        mine = view;
      } else {
        items.push(view);
      }
    }
    const canSubmit =
      viewer.memberId !== undefined &&
      !own &&
      group.status !== 'finished' &&
      cell.state === 'open' &&
      taskVisibleToPlayers(cell, now);
    return {
      dayIndex: day,
      revealAt: reveal.toISOString(),
      revealed,
      canSubmit,
      cameraOnly: group.settings.cameraOnly === true,
      ...(mine ? { mine } : {}),
      items,
      total,
      serverTime: now.toISOString(),
    };
  }

  /**
   * The day's photos for a meeting room's TV: seen as by a player who has not done the day, so
   * blurred until the reveal; links are signed for the owner, who may open both kinds.
   */
  async roomPhotos(group: Group, day: number, now: Date): Promise<RoomPhoto[]> {
    const cell = (await this.cells.list(group.id)).find((c) => c.dayIndex === day);
    if (!cell || cell.state !== 'open') {
      return [];
    }
    const revealed = now.getTime() >= revealAt(cell.opensAt, group.timezone).getTime();
    const [stored, members, complaints] = await Promise.all([
      this.submissions.listDay(group.id, day),
      this.members.list(group.id),
      this.complaints.listOpen(group.id),
    ]);
    const names = new Map(members.map((member) => [member.id, member]));
    const room: Viewer = { relation: 'member' };
    const photos: RoomPhoto[] = [];
    for (const sub of [...stored].sort((a, b) => a.submittedAt.getTime() - b.submittedAt.getTime())) {
      const author = names.get(sub.memberId);
      const open = complaints.filter((c) => c.dayIndex === day && c.authorMemberId === sub.memberId).length;
      const access = this.decide(room, false, sub, author?.status === 'active', open, revealed);
      if (!access.listed) {
        continue;
      }
      const link = (x: 'photo' | 'blur'): string =>
        this.signer.sign(
          // The room's own kind: the file is checked again as the room, never with the organizer's rights.
          { g: sub.groupId, d: sub.dayIndex, a: sub.memberId, v: sub.version, x, k: 'room', s: '' },
          now,
        );
      photos.push({
        displayName: author?.displayName ?? '',
        ...(author?.avatar ? { avatar: author.avatar } : {}),
        access: access.image === 'full' ? 'full' : 'blur',
        ...(access.image === 'full' ? { photoUrl: link('photo') } : {}),
        blurUrl: link('blur'),
        width: sub.width,
        height: sub.height,
      });
    }
    return photos;
  }

  /** Accepts a photo: checks the day, reads and re-encodes the image, stores the derived files only. */
  /**
   * Every day's photos as this viewer may see them, for the feed. Hidden photos and those of
   * members who are not active never appear here, whoever asks.
   */
  async feed(subject: SessionSubject, groupId: string): Promise<FeedEntry[]> {
    const now = this.clock();
    const group = await this.groupsService.getFor(subject, groupId);
    const viewer = await this.viewerOf(subject.kind, subject.id, group);
    const [members, complaints, cells, allLikes, commentCounts] = await Promise.all([
      this.members.list(groupId),
      this.complaints.listOpen(groupId),
      this.cells.list(groupId),
      this.likes.listByGroup(groupId),
      this.comments.countsByGroup(groupId, viewer.blocked),
    ]);
    const stored = await this.submissions.listByGroup(groupId, openedDayCount(cells));
    const names = new Map(members.map((member) => [member.id, member]));
    const cellOf = new Map(cells.map((cell) => [cell.dayIndex, cell]));
    const ownDays = new Set(
      stored.filter((sub) => sub.memberId === viewer.memberId && sub.status === 'visible').map((sub) => sub.dayIndex),
    );
    const entries: FeedEntry[] = [];
    for (const sub of stored) {
      const author = names.get(sub.memberId);
      const cell = cellOf.get(sub.dayIndex);
      if (sub.status !== 'visible' || author?.status !== 'active' || !cell || viewer.blocked?.has(sub.memberId)) {
        continue;
      }
      const open = complaints.filter((c) => c.dayIndex === sub.dayIndex && c.authorMemberId === sub.memberId).length;
      const revealed = now.getTime() >= revealAt(cell.opensAt, group.timezone).getTime();
      const access = this.decide(viewer, ownDays.has(sub.dayIndex), sub, true, open, revealed);
      if (!access.listed) {
        continue;
      }
      entries.push({
        view: this.toView(
          sub,
          author,
          access,
          {
            likes: this.likeInfo(
              allLikes,
              sub,
              access.image === 'full',
              viewer.memberId,
              names,
              group.settings.likesCountOnly,
            ),
            commentCount: access.image === 'full' ? (commentCounts.get(`${sub.dayIndex}/${sub.memberId}`) ?? 0) : 0,
          },
          subject,
          viewer,
          open,
          now,
          { members: names, names: group.settings.viewerNames !== false },
        ),
        dayIndex: sub.dayIndex,
        taskTitle: taskView(cell.task).title,
        revealAt: revealAt(cell.opensAt, group.timezone).toISOString(),
      });
    }
    return entries;
  }

  async submit(
    subject: SessionSubject,
    groupId: string,
    day: number,
    options: SubmitOptions,
    readBody: () => Promise<Buffer>,
  ): Promise<SubmissionView> {
    const now = this.clock();
    const group = await this.groupsService.getFor(subject, groupId);
    await this.engine.advance(groupId, now);
    const viewer = await this.viewerOf(subject.kind, subject.id, group);
    if (!viewer.memberId) {
      throw new ForbiddenException('not_playing');
    }
    const memberId = viewer.memberId;
    const cell = await this.openCell(group, day, now);
    const existing = await this.submissions.get(groupId, day, memberId);
    this.checkVersions(options, existing, cell, group, now);
    const bytes = await this.uploads.run(readBody);
    const processed = await this.processing.run(() => this.process(bytes));
    const takenAt = takenAtOf(processed.exifTime, group.timezone, now);
    const caption = options.caption ? options.caption.text : existing?.caption;
    const version = randomBytes(8).toString('hex');
    const paths = photoPaths(groupId, day, memberId, version);
    const submission: Submission = {
      groupId,
      dayIndex: day,
      memberId,
      version,
      photoPath: paths.photo,
      blurPath: paths.blur,
      width: processed.width,
      height: processed.height,
      submittedAt: existing?.submittedAt ?? now,
      updatedAt: now,
      ...(takenAt ? { takenAt } : {}),
      source: sourceOf(options.source),
      flags: flagsOf(
        group,
        sourceOf(options.source),
        takenAt !== undefined && cell.openedAt !== undefined && takenAt < cell.openedAt,
      ),
      status: 'visible',
      ...(caption ? { caption } : {}),
    };
    const discard = () => this.store.delete([paths.photo, paths.blur]).catch(() => undefined);
    let result: 'created' | 'replaced' | 'conflict';
    try {
      await this.store.put(paths.photo, processed.photo, 'image/jpeg');
      await this.store.put(paths.blur, processed.blur, 'image/jpeg');
      result = await this.submissions.put(submission, options.mode === 'create' ? null : (options.replaces ?? ''));
    } catch (error) {
      await discard();
      throw error;
    }
    if (result === 'conflict') {
      await discard();
      throw await this.conflictFor(options, groupId, day, memberId);
    }
    // The member may have been removed while the photo was processed; nothing of theirs may stay.
    if ((await this.members.get(groupId, memberId))?.status !== 'active') {
      await this.deleteMemberData(groupId, memberId);
      throw new ForbiddenException('not_playing');
    }
    if (result === 'replaced') {
      // Complaints and likes were about the earlier photo.
      await this.complaints.resolve(groupId, day, memberId, now);
      await this.likes.deleteForPhoto(groupId, day, memberId);
      await this.comments.deleteForPhoto(groupId, day, memberId);
    }
    if (result === 'replaced' && existing) {
      await this.store.delete([existing.photoPath, existing.blurPath]).catch((error: unknown) => {
        this.logger.warn(
          `could not delete replaced files in group ${groupTag(groupId)}: ${error instanceof Error ? error.name : 'unknown'}`,
        );
      });
    }
    this.events.toGroup(groupId, result === 'created' ? 'submission.created' : 'submission.replaced', {
      dayIndex: day,
      memberId,
    });
    const author = await this.members.get(groupId, memberId);
    const access = this.decide(viewer, true, submission, true, 0, false);
    return this.toView(
      submission,
      author,
      access,
      { likes: { count: 0, mine: false, canLike: false }, commentCount: 0 },
      subject,
      viewer,
      0,
      now,
    );
  }

  /** The author changes the caption of [day]'s photo, under the rules of replacing the photo itself. */
  async setCaption(
    subject: SessionSubject,
    groupId: string,
    day: number,
    body: { caption?: unknown; version?: unknown },
  ): Promise<SubmissionView> {
    const now = this.clock();
    // Access first: another group's caller learns nothing from a validation error.
    const group = await this.groupsService.getFor(subject, groupId);
    const caption = normalizeCaption(body?.caption);
    if (typeof body?.version !== 'string') {
      throw new BadRequestException('invalid_version');
    }
    const version = body.version;
    await this.engine.advance(groupId, now);
    const viewer = await this.viewerOf(subject.kind, subject.id, group);
    if (!viewer.memberId) {
      throw new ForbiddenException('not_playing');
    }
    const memberId = viewer.memberId;
    const cell = await this.openCell(group, day, now);
    const existing = await this.submissions.get(groupId, day, memberId);
    if (!existing) {
      throw new NotFoundException('no_photo');
    }
    this.checkReplaceable(existing, version, cell, group, now);
    const result = await this.submissions.setCaption(groupId, day, memberId, version, caption);
    if (result === 'missing') {
      throw new NotFoundException('no_photo');
    }
    if (result === 'mismatch') {
      throw new ConflictException('version_mismatch');
    }
    this.events.toGroup(groupId, 'submission.caption', { dayIndex: day, memberId });
    const mine = (await this.list(subject, groupId, day)).mine;
    if (!mine) {
      throw new NotFoundException('no_photo');
    }
    return mine;
  }

  /** The bytes behind a link, or undefined when the link must not work: the caller answers 404 either way. */
  async fileFor(token: string): Promise<{ bytes: Buffer; maxAgeSeconds: number } | undefined> {
    const now = this.clock();
    const verified = this.signer.verifyWithExpiry(token, now);
    if (!verified) {
      return undefined;
    }
    const { claims, expiresAt } = verified;
    const group = await this.groups.get(claims.g);
    const cell = group ? await this.cells.get(claims.g, claims.d) : undefined;
    const sub = cell ? await this.submissions.get(claims.g, claims.d, claims.a) : undefined;
    if (!group || !cell || !sub || sub.version !== claims.v) {
      return undefined;
    }
    const access =
      claims.k === 'room'
        ? await this.roomAccess(group, cell, sub, now)
        : (await this.accessFor(claims.k, claims.s, group, cell, sub, now)).access;
    const allowed = claims.x === 'photo' ? access.image === 'full' : access.listed && access.image !== 'none';
    if (!allowed) {
      return undefined;
    }
    const bytes = await this.store.get(claims.x === 'photo' ? sub.photoPath : sub.blurPath);
    if (!bytes) {
      return undefined;
    }
    return { bytes, maxAgeSeconds: Math.max(0, Math.floor((expiresAt.getTime() - now.getTime()) / 1000)) };
  }

  /** The one place that gathers the facts and asks [decidePhotoAccess]; lists, files and moderation all use it. */
  /** The author keeps their photo of [day] out of the final, or lets it back in. */
  async setHideFromFinal(subject: SessionSubject, groupId: string, day: number, hidden: boolean): Promise<void> {
    const group = await this.groupsService.getFor(subject, groupId);
    const viewer = await this.viewerOf(subject.kind, subject.id, group);
    if (!viewer.memberId || !(await this.submissions.setHideFromFinal(groupId, day, viewer.memberId, hidden))) {
      throw new NotFoundException('no_photo');
    }
    if (hidden) {
      await this.store.delete([finalVideoPath(groupId)]);
    }
  }

  /** A player opened [authorId]'s photo full screen; only a look at the full photo by someone else counts. */
  async recordView(subject: SessionSubject, groupId: string, day: number, authorId: string): Promise<void> {
    const group = await this.groupsService.getFor(subject, groupId);
    const [cell, sub] = await Promise.all([this.cells.get(groupId, day), this.submissions.get(groupId, day, authorId)]);
    if (!cell || !sub) {
      return;
    }
    const now = this.clock();
    const { viewer, access } = await this.accessFor(subject.kind, subject.id, group, cell, sub, now);
    if (viewer.memberId && viewer.memberId !== authorId && access.image === 'full') {
      await this.submissions.recordView(groupId, day, authorId, viewer.memberId, now);
    }
  }

  async accessFor(
    kind: SubjectKind,
    id: string,
    group: Group,
    cell: Cell,
    sub: Submission,
    now: Date,
  ): Promise<{ viewer: Viewer; access: PhotoAccess }> {
    const viewer = await this.viewerOf(kind, id, group);
    const ownVisible = viewer.memberId
      ? (await this.submissions.get(group.id, sub.dayIndex, viewer.memberId))?.status === 'visible'
      : false;
    const author = await this.members.get(group.id, sub.memberId);
    const openComplaints = await this.complaints.openCount(group.id, sub.dayIndex, sub.memberId);
    const revealed = now.getTime() >= revealAt(cell.opensAt, group.timezone).getTime();
    const access = this.decide(viewer, ownVisible, sub, author?.status === 'active', openComplaints, revealed);
    return { viewer, access };
  }

  private async roomAccess(group: Group, cell: Cell, sub: Submission, now: Date): Promise<PhotoAccess> {
    const author = await this.members.get(group.id, sub.memberId);
    const openComplaints = await this.complaints.openCount(group.id, sub.dayIndex, sub.memberId);
    const revealed = now.getTime() >= revealAt(cell.opensAt, group.timezone).getTime();
    return this.decide({ relation: 'member' }, false, sub, author?.status === 'active', openComplaints, revealed);
  }

  /** Removes every stored file of the group, including any left behind by an interrupted cleanup. */
  async deleteGroupFiles(groupId: string): Promise<void> {
    await this.store.deletePrefix(`groups/${groupId}/`);
  }

  /** Removes everything a member uploaded or filed, files first so no orphan survives a half-done call. */
  async deleteMemberData(groupId: string, memberId: string): Promise<void> {
    const group = await this.groups.get(groupId);
    const days = group?.game?.days ?? 0;
    const own = await this.submissions.listMember(groupId, memberId, days);
    for (const sub of own) {
      await this.store.deletePrefix(photoPaths(groupId, sub.dayIndex, memberId, '').prefix);
      await this.submissions.delete(groupId, sub.dayIndex, memberId);
    }
    await this.store.delete([finalVideoPath(groupId)]);
    // Own photo avatar files; the member record's avatar field is cleared by its caller.
    await this.store.deletePrefix(`groups/${groupId}/avatars/${memberId}/`);
    await this.complaints.deleteInvolving(groupId, memberId);
    await this.likes.deleteInvolving(groupId, memberId);
    await this.comments.deleteInvolving(groupId, memberId);
    await this.reports?.deleteInvolving(groupId, memberId);
    await this.notificationList?.deleteInvolving(groupId, memberId);
  }

  private async process(bytes: Buffer) {
    try {
      return await processPhoto(bytes);
    } catch (error) {
      if (error instanceof PhotoRejected) {
        if (error.code === 'invalid_image') {
          throw new UnprocessableEntityException('invalid_image');
        }
        throw new UnsupportedMediaTypeException(error.code);
      }
      throw error;
    }
  }

  private checkVersions(options: SubmitOptions, existing: Submission | undefined, cell: Cell, group: Group, now: Date) {
    if (options.mode === 'create') {
      if (existing) {
        throw new ConflictException({ message: 'already_submitted', version: existing.version });
      }
      return;
    }
    this.checkReplaceable(existing, options.replaces, cell, group, now);
  }

  /** What the author may still change of [existing]: the photo or its caption, until the day's reveal. */
  private checkReplaceable(
    existing: Submission | undefined,
    version: string | undefined,
    cell: Cell,
    group: Group,
    now: Date,
  ): void {
    if (!existing || existing.version !== version) {
      throw new ConflictException('version_mismatch');
    }
    if (existing.status === 'hidden') {
      throw new ConflictException('photo_hidden');
    }
    if (now.getTime() >= revealAt(cell.opensAt, group.timezone).getTime()) {
      throw new ConflictException('reveal_passed');
    }
  }

  /** The day's cell while players may still upload to it; the game must still run. */
  private async openCell(group: Group, day: number, now: Date): Promise<Cell> {
    const current = await this.groups.get(group.id);
    if (current?.status === 'finished') {
      throw new ConflictException('game_finished');
    }
    const cell = await this.dayCell(group, day);
    if (cell.state !== 'open' || !taskVisibleToPlayers(cell, now)) {
      throw new ConflictException('day_not_open');
    }
    return cell;
  }

  private async conflictFor(options: SubmitOptions, groupId: string, day: number, memberId: string) {
    if (options.mode === 'replace') {
      return new ConflictException('version_mismatch');
    }
    const winner = await this.submissions.get(groupId, day, memberId);
    return new ConflictException({ message: 'already_submitted', version: winner?.version });
  }

  private async dayCell(group: Group, day: number): Promise<Cell> {
    const cell = group.game ? await this.cells.get(group.id, day) : undefined;
    if (!cell) {
      throw new NotFoundException('no_such_day');
    }
    return cell;
  }

  /** Who is looking and which member record, if any, plays for them. */
  async viewerOf(kind: SubjectKind, id: string, group: Group): Promise<Viewer> {
    if (kind === 'organizer') {
      if (id !== group.ownerUid) {
        return { relation: 'outsider' };
      }
      const playing = (await this.members.list(group.id)).find((m) => m.organizerUid === id && m.status === 'active');
      return { relation: 'owner', memberId: playing?.id, ...blocksOf(playing) };
    }
    const member = await this.members.get(group.id, id);
    if (!member) {
      return { relation: 'outsider' };
    }
    if (member.status === 'active') {
      return { relation: 'member', memberId: member.id, ...blocksOf(member) };
    }
    return { relation: member.status };
  }

  private decide(
    viewer: Viewer,
    ownVisibleSubmission: boolean,
    sub: Submission,
    authorActive: boolean,
    openComplaints: number,
    revealed: boolean,
  ): PhotoAccess {
    const asViewer: PhotoViewer = { relation: viewer.relation, memberId: viewer.memberId, ownVisibleSubmission };
    return decidePhotoAccess(
      asViewer,
      { authorMemberId: sub.memberId, authorActive, hidden: sub.status === 'hidden', openComplaints },
      revealed,
    );
  }

  /** Likes of one photo as the viewer may see them; a blurred photo shows none. */
  private likeInfo(
    all: Like[],
    sub: Submission,
    visibleInFull: boolean,
    viewerMemberId: string | undefined,
    members: ReadonlyMap<string, Member>,
    countOnly: boolean,
  ): LikeInfo {
    if (!visibleInFull) {
      return { count: 0, mine: false, canLike: false };
    }
    const likers = all
      .filter((l) => l.dayIndex === sub.dayIndex && l.authorMemberId === sub.memberId)
      .filter((l) => members.get(l.likerMemberId)?.status === 'active')
      .sort((a, b) => a.createdAt.getTime() - b.createdAt.getTime());
    const info: LikeInfo = {
      count: likers.length,
      mine: likers.some((l) => l.likerMemberId === viewerMemberId),
      canLike: viewerMemberId !== undefined && viewerMemberId !== sub.memberId && sub.status === 'visible',
    };
    if (!countOnly) {
      info.by = likers.map((l) => {
        const member = members.get(l.likerMemberId)!;
        return {
          memberId: member.id,
          displayName: member.displayName,
          ...(member.avatar ? { avatar: member.avatar } : {}),
        };
      });
    }
    return info;
  }

  private toView(
    sub: Submission,
    author: Pick<Member, 'displayName' | 'avatar'> | undefined,
    access: PhotoAccess,
    social: { likes: LikeInfo; commentCount: number },
    subject: SessionSubject,
    viewer: Viewer,
    openComplaints: number,
    now: Date,
    audience?: { members: ReadonlyMap<string, Member>; names: boolean },
  ): SubmissionView {
    const link = (x: 'photo' | 'blur'): string =>
      this.signer.sign(
        { g: sub.groupId, d: sub.dayIndex, a: sub.memberId, v: sub.version, x, k: subject.kind, s: subject.id },
        now,
      );
    const mine = sub.memberId === viewer.memberId;
    const view: SubmissionView = {
      memberId: sub.memberId,
      displayName: author?.displayName ?? '',
      ...(author?.avatar ? { avatar: author.avatar } : {}),
      submittedAt: sub.submittedAt.toISOString(),
      access: access.image === 'full' ? 'full' : 'blur',
      likes: social.likes,
      commentCount: social.commentCount,
      blurUrl: link('blur'),
      width: sub.width,
      height: sub.height,
      mine,
    };
    if (access.image === 'full') {
      view.photoUrl = link('photo');
    }
    // A blurred photo's caption would give the task away.
    if (sub.caption && (access.image === 'full' || mine)) {
      view.caption = sub.caption;
    }
    if (mine) {
      view.version = sub.version;
      view.hideFromFinal = sub.hideFromFinal === true;
      if (audience) {
        view.views = viewsOf(sub, audience.members, audience.names);
      }
    }
    if (mine || access.moderation) {
      view.status = sub.status;
    }
    if (access.moderation) {
      view.moderation = {
        takenBefore: sub.flags.takenBefore,
        offRule: sub.flags.offRule === true,
        ...(sub.takenAt ? { takenAt: sub.takenAt.toISOString() } : {}),
        source: sub.source,
        openComplaints,
      };
    }
    return view;
  }
}

function sourceOf(value: string | undefined): UploadSource {
  return value === 'camera' || value === 'gallery' ? value : 'unknown';
}

/** The other active players who opened [sub], in the order they first did. */
function viewsOf(
  sub: Submission,
  members: ReadonlyMap<string, Member>,
  withNames: boolean,
): NonNullable<SubmissionView['views']> {
  const others = [...members.values()].filter((member) => member.status === 'active' && member.id !== sub.memberId);
  const otherIds = new Set(others.map((member) => member.id));
  const seen = Object.entries(sub.viewers ?? {})
    .filter(([viewerId]) => otherIds.has(viewerId))
    .sort(([, a], [, b]) => a.getTime() - b.getTime());
  return {
    count: seen.length,
    total: others.length,
    ...(withNames ? { names: seen.map(([viewerId]) => members.get(viewerId)!.displayName) } : {}),
  };
}

/**
 * A photo without EXIF is not marked: some cameras and the web write no date, and a false mark
 * would accuse an honest player.
 */
function flagsOf(group: Group, source: UploadSource, takenBefore: boolean): Submission['flags'] {
  const offRule = group.settings.cameraOnly === true && (source !== 'camera' || takenBefore);
  return { takenBefore, ...(offRule ? { offRule } : {}) };
}
