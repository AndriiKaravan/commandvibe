import { ConflictException, Inject, Injectable } from '@nestjs/common';
import sharp from 'sharp';
import { Group, SessionSubject, Submission } from '../data/models';
import {
  CELLS,
  CellRepository,
  LIKES,
  LikeRepository,
  MEMBERS,
  MemberRepository,
  SUBMISSIONS,
  SubmissionRepository,
} from '../data/repositories';
import { openedDayCount } from '../game/opened-days';
import { taskView } from '../game/views';
import { GroupsService } from '../groups/groups.service';
import { PrizesView, prizesView } from '../groups/prizes';
import { PHOTO_STORE, PhotoStore } from '../photos/photo-store';
import { PointsService } from '../points/points.service';

interface Person {
  displayName: string;
  avatar?: string;
}

/** The end of the game as everyone sees it: places, awards, prizes. */
export interface FinalView {
  top: (Person & { rank: number; points: number })[];
  nominations: {
    fastest?: Person & { firstPlaces: number };
    popularPhoto?: Person & { dayIndex: number; likes: number };
    sympathy?: Person & { fans: number };
  };
  prizes: PrizesView;
}

/** What the organizer learns about the group, never about a person (design 10). */
export interface HrReport {
  engagement: { joined: number; active: number; played: number; playedShare: number };
  days: { dayIndex: number; done: number; total: number; share: number }[];
  tasks: { dayIndex: number; title: string; done: number; likes: number }[];
}

const collageColumns = 4;
const collageTile = 400;
const collagePhotos = 12;
const watermarkHeight = 72;

const round2 = (value: number): number => Math.round(value * 100) / 100;

@Injectable()
export class FinalService {
  constructor(
    private readonly groups: GroupsService,
    private readonly points: PointsService,
    @Inject(MEMBERS) private readonly members: MemberRepository,
    @Inject(SUBMISSIONS) private readonly submissions: SubmissionRepository,
    @Inject(CELLS) private readonly cells: CellRepository,
    @Inject(LIKES) private readonly likes: LikeRepository,
    @Inject(PHOTO_STORE) private readonly store: PhotoStore,
  ) {}

  async final(subject: SessionSubject, groupId: string): Promise<FinalView> {
    const group = await this.finishedGroup(subject, groupId);
    const snapshot = await this.points.snapshot(groupId);
    const person = (id: string): Person | undefined => {
      const member = snapshot.players.find((m) => m.id === id);
      return member && { displayName: member.displayName, ...(member.avatar ? { avatar: member.avatar } : {}) };
    };
    const scored = snapshot.players
      .map((m) => ({ id: m.id, points: snapshot.totals.get(m.id) ?? 0 }))
      .sort((a, b) => b.points - a.points);
    const ranked = scored.map((s) => ({ ...s, rank: 1 + scored.filter((o) => o.points > s.points).length }));
    const top = ranked
      .filter((s) => s.rank <= 3 && s.points > 0)
      .map((s) => ({ ...person(s.id)!, rank: s.rank, points: s.points }));

    const firsts = new Map<string, number>();
    for (const entry of snapshot.entries) {
      if (entry.kind === 'speed' && entry.detail === 1) {
        firsts.set(entry.memberId, (firsts.get(entry.memberId) ?? 0) + 1);
      }
    }
    const fastest = leader(firsts);
    const popular = await this.popularPhotos(group, 1);
    const sympathy = leader(snapshot.fans);
    return {
      top,
      nominations: {
        ...(fastest ? { fastest: { ...person(fastest.id)!, firstPlaces: fastest.value } } : {}),
        ...(popular[0]
          ? {
              popularPhoto: {
                ...person(popular[0].sub.memberId)!,
                dayIndex: popular[0].sub.dayIndex,
                likes: popular[0].likes,
              },
            }
          : {}),
        ...(sympathy ? { sympathy: { ...person(sympathy.id)!, fans: sympathy.value } } : {}),
      },
      // The final opens the surprise for everyone.
      prizes: prizesView({ ...group, status: 'finished' }, true),
    };
  }

  /** A grid of the most liked photos with the group's name on a band at the bottom. */
  async collage(subject: SessionSubject, groupId: string): Promise<Buffer> {
    const group = await this.finishedGroup(subject, groupId);
    const photos = await this.popularPhotos(group, collagePhotos);
    const rows = Math.max(1, Math.ceil(photos.length / collageColumns));
    const width = collageColumns * collageTile;
    const height = rows * collageTile + watermarkHeight;
    const tiles = await Promise.all(
      photos.map(async ({ sub }, index) => {
        const bytes = await this.store.get(sub.photoPath);
        const input = bytes
          ? await sharp(bytes).resize(collageTile, collageTile, { fit: 'cover' }).jpeg().toBuffer()
          : await sharp({
              create: { width: collageTile, height: collageTile, channels: 3, background: '#d9d4f0' },
            })
              .jpeg()
              .toBuffer();
        return {
          input,
          left: (index % collageColumns) * collageTile,
          top: Math.floor(index / collageColumns) * collageTile,
        };
      }),
    );
    const band = Buffer.from(
      `<svg width="${width}" height="${watermarkHeight}" xmlns="http://www.w3.org/2000/svg">` +
        `<rect width="100%" height="100%" fill="#1d1a36"/>` +
        `<text x="24" y="${watermarkHeight / 2 + 12}" font-family="DejaVu Sans, Arial, sans-serif" font-size="32" font-weight="bold" fill="#ffffff">` +
        `CommandVibe · ${escapeXml(group.name)}</text></svg>`,
    );
    return sharp({ create: { width, height, channels: 3, background: '#f4f2fb' } })
      .composite([...tiles, { input: band, left: 0, top: rows * collageTile }])
      .jpeg({ quality: 85 })
      .toBuffer();
  }

  async report(ownerUid: string, groupId: string): Promise<HrReport> {
    await this.groups.owned(ownerUid, groupId);
    const [members, cells, likes] = await Promise.all([
      this.members.list(groupId),
      this.cells.list(groupId),
      this.likes.listByGroup(groupId),
    ]);
    const stored = await this.submissions.listByGroup(groupId, openedDayCount(cells));
    const active = members.filter((m) => m.status === 'active');
    const activeIds = new Set(active.map((m) => m.id));
    const visible = stored.filter((s) => s.status === 'visible' && activeIds.has(s.memberId));
    const played = new Set(visible.map((s) => s.memberId)).size;
    const opened = cells.filter((c) => c.state === 'open').sort((a, b) => a.dayIndex - b.dayIndex);
    const doneOn = (day: number) => visible.filter((s) => s.dayIndex === day).length;
    const likesOn = (day: number) =>
      likes.filter((l) => l.dayIndex === day && activeIds.has(l.likerMemberId) && l.likerMemberId !== l.authorMemberId)
        .length;
    return {
      engagement: {
        joined: members.filter((m) => m.status !== 'pending').length,
        active: active.length,
        played,
        playedShare: active.length ? round2(played / active.length) : 0,
      },
      days: opened.map((c) => ({
        dayIndex: c.dayIndex,
        done: doneOn(c.dayIndex),
        total: active.length,
        share: active.length ? round2(doneOn(c.dayIndex) / active.length) : 0,
      })),
      tasks: opened
        .map((c) => ({
          dayIndex: c.dayIndex,
          title: taskView(c.task).title.uk,
          done: doneOn(c.dayIndex),
          likes: likesOn(c.dayIndex),
        }))
        .sort((a, b) => b.done - a.done || b.likes - a.likes),
    };
  }

  /** The report as CSV for a spreadsheet: three sections, no names. */
  async reportCsv(ownerUid: string, groupId: string): Promise<string> {
    const report = await this.report(ownerUid, groupId);
    const lines = [
      'joined,active,played,played_share',
      [
        report.engagement.joined,
        report.engagement.active,
        report.engagement.played,
        report.engagement.playedShare,
      ].join(','),
      '',
      'day,done,total,share',
      ...report.days.map((d) => [d.dayIndex + 1, d.done, d.total, d.share].join(',')),
      '',
      'day,task,done,likes',
      ...report.tasks.map((t) => [t.dayIndex + 1, csvCell(t.title), t.done, t.likes].join(',')),
    ];
    // The byte-order mark makes Excel read the Cyrillic titles as UTF-8.
    return '\uFEFF' + lines.join('\n') + '\n';
  }

  private async finishedGroup(subject: SessionSubject, groupId: string): Promise<Group> {
    const group = await this.groups.getFor(subject, groupId);
    if (group.status !== 'finished') {
      throw new ConflictException('not_finished');
    }
    return group;
  }

  private async popularPhotos(group: Group, count: number): Promise<{ sub: Submission; likes: number }[]> {
    const [members, cells, likes] = await Promise.all([
      this.members.list(group.id),
      this.cells.list(group.id),
      this.likes.listByGroup(group.id),
    ]);
    const activeIds = new Set(members.filter((m) => m.status === 'active').map((m) => m.id));
    const stored = await this.submissions.listByGroup(group.id, openedDayCount(cells));
    return stored
      .filter((s) => s.status === 'visible' && activeIds.has(s.memberId))
      .map((sub) => ({
        sub,
        likes: likes.filter(
          (l) =>
            l.dayIndex === sub.dayIndex &&
            l.authorMemberId === sub.memberId &&
            activeIds.has(l.likerMemberId) &&
            l.likerMemberId !== l.authorMemberId,
        ).length,
      }))
      .sort((a, b) => b.likes - a.likes || a.sub.submittedAt.getTime() - b.sub.submittedAt.getTime())
      .slice(0, count);
  }
}

/** The single highest value; none when nobody scored or two share it. */
function leader(values: Map<string, number>): { id: string; value: number } | undefined {
  const sorted = [...values].filter(([, v]) => v > 0).sort((a, b) => b[1] - a[1]);
  if (sorted.length === 0 || (sorted[1] && sorted[1][1] === sorted[0][1])) {
    return undefined;
  }
  return { id: sorted[0][0], value: sorted[0][1] };
}

function escapeXml(text: string): string {
  return text.replace(/[<>&'"]/g, (c) => `&#${c.charCodeAt(0)};`);
}

/** A spreadsheet must not run a title as a formula. */
function csvCell(text: string): string {
  const safe = /^[=+\-@]/.test(text) ? `'${text}` : text;
  return `"${safe.replace(/"/g, '""')}"`;
}
