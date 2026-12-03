import { ForbiddenException, Inject, Injectable } from '@nestjs/common';
import { SessionSubject } from '../data/models';
import {
  CELLS,
  COMMENTS,
  CellRepository,
  CommentRepository,
  SUBMISSIONS,
  SubmissionRepository,
} from '../data/repositories';
import { openedDayCount } from '../game/opened-days';
import { GroupsService } from '../groups/groups.service';
import { PHOTO_STORE, PhotoStore } from '../photos/photo-store';
import { PhotosService } from '../photos/photos.service';
import { PointsService } from '../points/points.service';
import { ZipEntry, zipFiles } from './zip';

const json = (value: unknown): Buffer => Buffer.from(JSON.stringify(value, null, 2), 'utf8');
const twoDigits = (day: number): string => String(day + 1).padStart(2, '0');

/** "My data" as a ZIP: the person's own profile, photos, comments and points; nobody else's. */
@Injectable()
export class ExportService {
  constructor(
    private readonly groups: GroupsService,
    private readonly photos: PhotosService,
    private readonly points: PointsService,
    @Inject(SUBMISSIONS) private readonly submissions: SubmissionRepository,
    @Inject(COMMENTS) private readonly comments: CommentRepository,
    @Inject(CELLS) private readonly cells: CellRepository,
    @Inject(PHOTO_STORE) private readonly store: PhotoStore,
  ) {}

  async export(subject: SessionSubject, groupId: string): Promise<Buffer> {
    const group = await this.groups.getFor(subject, groupId);
    const viewer = await this.photos.viewerOf(subject.kind, subject.id, group);
    const memberId = viewer.memberId;
    if (!memberId) {
      throw new ForbiddenException('not_playing');
    }
    const days = openedDayCount(await this.cells.list(groupId));
    const [mine, all, journal] = await Promise.all([
      this.submissions.listMember(groupId, memberId, days),
      this.submissions.listByGroup(groupId, days),
      this.points.journalFor(subject, groupId),
    ]);
    const myComments = [];
    for (const sub of all) {
      for (const comment of await this.comments.listForPhoto(groupId, sub.dayIndex, sub.memberId)) {
        if (comment.memberId === memberId) {
          myComments.push({ day: comment.dayIndex + 1, text: comment.text, at: comment.createdAt.toISOString() });
        }
      }
    }
    const entries: ZipEntry[] = [
      json({
        group: group.name,
        displayName: (await this.groups.memberName(groupId, memberId)) ?? '',
        exportedAt: new Date().toISOString(),
        photos: mine.length,
      }),
    ].map((data) => ({ name: 'profile.json', data }));
    entries.push({ name: 'points.json', data: json(journal) });
    entries.push({ name: 'comments.json', data: json(myComments) });
    const captions = [...mine]
      .sort((a, b) => a.dayIndex - b.dayIndex)
      .flatMap((sub) => (sub.caption ? [{ day: sub.dayIndex + 1, text: sub.caption }] : []));
    entries.push({ name: 'captions.json', data: json(captions) });
    for (const sub of mine.sort((a, b) => a.dayIndex - b.dayIndex)) {
      const bytes = await this.store.get(sub.photoPath);
      if (bytes) {
        entries.push({ name: `photos/day-${twoDigits(sub.dayIndex)}.jpg`, data: bytes });
      }
    }
    return zipFiles(entries);
  }
}
