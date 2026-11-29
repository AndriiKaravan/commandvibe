import { groupTag, logEvent } from '../common/observability';
import { ConflictException, HttpException, HttpStatus, Inject, Injectable, NotFoundException } from '@nestjs/common';
import sharp from 'sharp';
import { Cell, GameSummary, Group, Language, Member, SessionSubject, Submission, languageOf } from '../data/models';
import { revealAt } from '../game/game-time';
import { planVideo } from './video-plan';
import { renderVideo } from './video-render';
import {
  CELLS,
  CellRepository,
  LIKES,
  LikeRepository,
  MEMBERS,
  ORGANIZERS,
  OrganizerRepository,
  MemberRepository,
  SUBMISSIONS,
  SubmissionRepository,
} from '../data/repositories';
import { openedDayCount } from '../game/opened-days';
import { taskView } from '../game/views';
import { GroupsService } from '../groups/groups.service';
import { PrizesView, prizesView } from '../groups/prizes';
import { PHOTO_STORE, PhotoStore, finalVideoPath } from '../photos/photo-store';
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
  engagement: { joined: number; active: number; played: number; playedShare: number; averageShare: number };
  /** `change`: the share against the day before; absent on the first day. */
  days: { dayIndex: number; done: number; total: number; share: number; likes: number; change?: number }[];
  tasks: { dayIndex: number; title: string; done: number; likes: number }[];
  /** Only departments of [minDepartment] players or more; `hidden` counts the smaller ones (design 10). */
  departments?: { items: DepartmentLine[]; hidden: number };
  /** The organizer's game finished before this one, in the same numbers. */
  previous?: Omit<GameSummary, 'groupId' | 'finishedAt'> & { finishedAt: string };
}

export interface DepartmentLine {
  name: string;
  active: number;
  played: number;
  playedShare: number;
  averageShare: number;
}

/** Below this a department is a handful of people one could single out; it is left out. */
export const minDepartment = 5;

const collageColumns = 4;
const collageTile = 400;
const collagePhotos = 12;
const watermarkHeight = 72;

const round2 = (value: number): number => Math.round(value * 100) / 100;

/** One render at a time per instance: ffmpeg takes the whole CPU for a while. */
let rendering = false;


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
    @Inject(ORGANIZERS) private readonly organizers: OrganizerRepository,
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

  /**
   * Renders the final video and keeps it with the group's files, so the group's erase takes it too.
   * Rendered inside the organizer's request: Cloud Run slows a container's CPU once it has answered.
   */
  async renderFinalVideo(
    ownerUid: string,
    groupId: string,
  ): Promise<{ seconds: number; photos: number; size: number }> {
    const owned = await this.groups.owned(ownerUid, groupId);
    if (owned.status !== 'finished') {
      throw new ConflictException('not_finished');
    }
    if (rendering) {
      throw new HttpException('video_busy', HttpStatus.TOO_MANY_REQUESTS);
    }
    rendering = true;
    try {
      const final = await this.final({ kind: 'organizer', id: ownerUid }, groupId);
      const language = languageOf(owned);
      const cells = (await this.cells.list(groupId)).filter((cell) => cell.state === 'open');
      const photos = (await this.popularPhotos(owned, Number.MAX_SAFE_INTEGER)).map(({ sub, likes }) => ({
        dayIndex: sub.dayIndex,
        memberId: sub.memberId,
        likes,
        submittedAt: sub.submittedAt,
        path: sub.photoPath,
      }));
      const plan = planVideo({
        groupName: owned.name,
        days: cells.map((cell) => {
          return { dayIndex: cell.dayIndex, title: titleIn(taskView(cell.task).title, language) };
        }),
        photos,
        top: final.top.map((person) => person.displayName),
        language,
      });
      const renderStarted = Date.now();
      let video: Buffer;
      try {
        video = await renderVideo(plan, (path) => this.store.get(path));
      } catch (error) {
        logEvent('ERROR', 'video_failed', {
          group: groupTag(groupId),
          error: error instanceof Error ? error.name : 'unknown',
        });
        throw error;
      }
      logEvent('INFO', 'video_rendered', {
        durationMs: Date.now() - renderStarted,
        seconds: plan.reduce((sum, slide) => sum + slide.seconds, 0),
      });
      await this.store.put(finalVideoPath(groupId), video, 'video/mp4');
      return {
        seconds: plan.reduce((sum, slide) => sum + slide.seconds, 0),
        photos: plan.filter((slide) => slide.kind === 'day').length,
        size: video.length,
      };
    } finally {
      rendering = false;
    }
  }

  async finalVideo(ownerUid: string, groupId: string): Promise<Buffer> {
    await this.groups.owned(ownerUid, groupId);
    const video = await this.store.get(finalVideoPath(groupId));
    if (!video) {
      throw new NotFoundException('no_video');
    }
    return video;
  }

  /** Keeps a finished game's numbers on its organizer before the group is erased. */
  async rememberGame(group: Group): Promise<void> {
    if (group.status === 'finished') {
      await this.report(group.ownerUid, group.id);
    }
  }

  async report(ownerUid: string, groupId: string): Promise<HrReport> {
    const group = await this.groups.owned(ownerUid, groupId);
    const [members, cells, likes] = await Promise.all([
      this.members.list(groupId),
      this.cells.list(groupId),
      this.likes.listByGroup(groupId),
    ]);
    const stored = await this.submissions.listByGroup(groupId, openedDayCount(cells));
    const active = members.filter((m) => m.status === 'active');
    const activeIds = new Set(active.map((m) => m.id));
    const visible = stored.filter((s) => s.status === 'visible' && activeIds.has(s.memberId));
    const opened = cells.filter((c) => c.state === 'open').sort((a, b) => a.dayIndex - b.dayIndex);
    const doneOn = (day: number) => visible.filter((s) => s.dayIndex === day).length;
    const likesOn = (day: number) =>
      likes.filter((l) => l.dayIndex === day && activeIds.has(l.likerMemberId) && l.likerMemberId !== l.authorMemberId)
        .length;
    const days = opened.map((c, index) => {
      const share = active.length ? round2(doneOn(c.dayIndex) / active.length) : 0;
      const before =
        index > 0 && active.length ? round2(doneOn(opened[index - 1].dayIndex) / active.length) : undefined;
      return {
        dayIndex: c.dayIndex,
        done: doneOn(c.dayIndex),
        total: active.length,
        share,
        likes: likesOn(c.dayIndex),
        ...(before !== undefined ? { change: round2(share - before) } : {}),
      };
    });
    const played = new Set(visible.map((s) => s.memberId)).size;
    const report: HrReport = {
      engagement: {
        joined: members.filter((m) => m.status !== 'pending').length,
        active: active.length,
        played,
        playedShare: active.length ? round2(played / active.length) : 0,
        averageShare: averageOf(days.map((day) => day.share)),
      },
      days,
      tasks: opened
        .map((c) => ({
          dayIndex: c.dayIndex,
          title: titleIn(taskView(c.task).title, languageOf(group)),
          done: doneOn(c.dayIndex),
          likes: likesOn(c.dayIndex),
        }))
        .sort((a, b) => b.done - a.done || b.likes - a.likes),
      ...departmentsOf(active, visible, opened.length),
    };
    return this.withPrevious(group, report, visible.length, cells);
  }

  /** Saves this finished game's numbers and adds the organizer's game before it. */
  private async withPrevious(group: Group, report: HrReport, photos: number, cells: Cell[]): Promise<HrReport> {
    const last = cells[cells.length - 1];
    if (group.status === 'finished' && last) {
      await this.organizers.saveGameSummary(group.ownerUid, {
        groupId: group.id,
        groupName: group.name,
        finishedAt: revealAt(last.opensAt, group.timezone),
        days: cells.length,
        active: report.engagement.active,
        playedShare: report.engagement.playedShare,
        averageShare: report.engagement.averageShare,
        photos,
      });
    }
    const summaries = (await this.organizers.get(group.ownerUid))?.gameSummaries ?? [];
    const mine = summaries.find((item) => item.groupId === group.id);
    const previous = summaries.find(
      (item) => item.groupId !== group.id && (!mine || item.finishedAt.getTime() <= mine.finishedAt.getTime()),
    );
    if (!previous) {
      return report;
    }
    // eslint-disable-next-line @typescript-eslint/no-unused-vars
    const { groupId, finishedAt, ...numbers } = previous;
    return { ...report, previous: { ...numbers, finishedAt: finishedAt.toISOString() } };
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
      'day,done,total,share,likes,change',
      ...report.days.map((d) => [d.dayIndex + 1, d.done, d.total, d.share, d.likes, d.change ?? ''].join(',')),
      '',
      'day,task,done,likes',
      ...report.tasks.map((t) => [t.dayIndex + 1, csvCell(t.title), t.done, t.likes].join(',')),
      ...(report.departments
        ? [
            '',
            'department,active,played,played_share,average_share',
            ...report.departments.items.map((d) =>
              [csvCell(d.name), d.active, d.played, d.playedShare, d.averageShare].join(','),
            ),
          ]
        : []),
      ...(report.previous
        ? [
            '',
            'previous_group,finished,days,active,played_share,average_share,photos',
            [
              csvCell(report.previous.groupName),
              report.previous.finishedAt.slice(0, 10),
              report.previous.days,
              report.previous.active,
              report.previous.playedShare,
              report.previous.averageShare,
              report.previous.photos,
            ].join(','),
          ]
        : []),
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
      .filter((s) => s.status === 'visible' && activeIds.has(s.memberId) && !s.hideFromFinal)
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

function titleIn(title: { uk: string; en?: string }, language: Language): string {
  return (language === 'en' && title.en) || title.uk;
}

/** A spreadsheet must not run a title as a formula. */
function csvCell(text: string): string {
  const safe = /^[=+\-@\t\r]/.test(text) ? `'${text}` : text;
  return `"${safe.replace(/"/g, '""')}"`;
}

function averageOf(values: number[]): number {
  return values.length ? round2(values.reduce((sum, value) => sum + value, 0) / values.length) : 0;
}

/** Departments of [minDepartment] players or more; absent when nobody chose one. */
function departmentsOf(active: Member[], visible: Submission[], openedDays: number): Pick<HrReport, 'departments'> {
  const byName = new Map<string, Member[]>();
  for (const member of active) {
    if (member.department) {
      byName.set(member.department, [...(byName.get(member.department) ?? []), member]);
    }
  }
  if (byName.size === 0) {
    return {};
  }
  const items: DepartmentLine[] = [];
  let hidden = 0;
  for (const [name, people] of [...byName].sort(([a], [b]) => a.localeCompare(b, 'uk'))) {
    if (people.length < minDepartment) {
      hidden++;
      continue;
    }
    const ids = new Set(people.map((member) => member.id));
    const theirs = visible.filter((sub) => ids.has(sub.memberId));
    const played = new Set(theirs.map((sub) => sub.memberId)).size;
    items.push({
      name,
      active: people.length,
      played,
      playedShare: round2(played / people.length),
      averageShare: openedDays ? round2(theirs.length / (people.length * openedDays)) : 0,
    });
  }
  // Everyone outside the listed lines can be worked out by subtraction from the totals, so they must
  // be five or more too: fold the smallest listed departments into them until they are.
  let outside = active.length - items.reduce((sum, line) => sum + line.active, 0);
  while (outside > 0 && outside < minDepartment && items.length > 0) {
    const smallest = items.reduce((min, line) => (line.active < min.active ? line : min));
    items.splice(items.indexOf(smallest), 1);
    outside += smallest.active;
    hidden++;
  }
  return { departments: { items, hidden } };
}
