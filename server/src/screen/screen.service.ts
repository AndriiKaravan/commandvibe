import { Inject, Injectable, NotFoundException } from '@nestjs/common';
import { CLOCK } from '../auth/session.service';
import { hashToken, newToken, safeEqual } from '../common/tokens';
import { CELLS, CellRepository, GROUPS, GroupRepository } from '../data/repositories';
import { PhotosService } from '../photos/photos.service';
import { RoomPhoto } from '../photos/views';
import { GameEngine } from '../game/game-engine';
import { TodayView } from '../game/views';
import { GroupsService, PUBLIC_APP_URL } from '../groups/groups.service';
import { ProgressService } from '../progress/progress.service';
import { StandingsService } from '../standings/standings.service';

/** How many leaders the big screen shows. */
export const screenLeaders = 8;

/** What a TV in the meeting room shows: no member ids, nobody's own markers, no tasks ahead. */
export interface ScreenView {
  groupName: string;
  today: TodayView;
  progress?: { done: number; total: number };
  /** The day's photos as the room may see them. */
  photos: RoomPhoto[];
  /** When the next day of the game opens; absent on the last day. */
  nextDayAt?: string;
  leaders: { displayName: string; avatar?: string; points: number; rank: number }[];
  serverTime: string;
}

/** The read-only big-screen link: `<groupId>.<secret>`, only the secret's hash is stored. */
@Injectable()
export class ScreenService {
  constructor(
    @Inject(GROUPS) private readonly groups: GroupRepository,
    @Inject(CLOCK) private readonly clock: () => Date,
    @Inject(PUBLIC_APP_URL) private readonly appUrl: string,
    private readonly groupsService: GroupsService,
    private readonly engine: GameEngine,
    private readonly progress: ProgressService,
    private readonly standings: StandingsService,
    private readonly photos: PhotosService,
    @Inject(CELLS) private readonly cells: CellRepository,
  ) {}

  /** A new link; the previous one stops working. */
  async issue(ownerUid: string, groupId: string): Promise<{ url: string }> {
    await this.groupsService.owned(ownerUid, groupId);
    const secret = newToken();
    await this.groups.update(groupId, { screenSecretHash: hashToken(secret) });
    return { url: `${this.appUrl}/screen/${groupId}.${secret}` };
  }

  async revoke(ownerUid: string, groupId: string): Promise<void> {
    await this.groupsService.owned(ownerUid, groupId);
    await this.groups.update(groupId, { screenSecretHash: undefined });
  }

  async view(token: string): Promise<ScreenView> {
    const [groupId, secret] = token.split('.');
    const group = groupId && secret ? await this.groups.get(groupId) : undefined;
    if (!group?.screenSecretHash || !safeEqual(group.screenSecretHash, hashToken(secret))) {
      throw new NotFoundException();
    }
    // Reads go through the owner's access, but every view below is cut down to what a room may see.
    const owner = { kind: 'organizer' as const, id: group.ownerUid };
    const now = this.clock();
    const [today, progress, standings, cells] = await Promise.all([
      this.engine.today(owner, group.id, now, { asScreen: true }),
      this.progress.progressFor(owner, group.id),
      this.standings.standings(owner, group.id),
      this.cells.list(group.id),
    ]);
    const photos = today.day ? await this.photos.roomPhotos(group, today.day.dayIndex, now) : [];
    const next = cells.find((cell) => cell.opensAt.getTime() > now.getTime());
    // A day waiting for its wheel is not open yet, but the room watches it all the same.
    const dayIndex = today.day?.dayIndex ?? progress.currentDay;
    const current = dayIndex === undefined ? undefined : progress.days[dayIndex];
    return {
      groupName: group.name,
      today: forRoom(today),
      ...(current ? { progress: { done: current.done, total: current.total } } : {}),
      photos,
      ...(next ? { nextDayAt: next.opensAt.toISOString() } : {}),
      leaders: standings.items.slice(0, screenLeaders).map((item) => ({
        displayName: item.displayName,
        ...(item.avatar ? { avatar: item.avatar } : {}),
        points: item.points,
        rank: item.rank,
      })),
      serverTime: now.toISOString(),
    };
  }
}

/** Drops member ids and the owner's own markers; names on the people wheel stay. */
function forRoom(today: TodayView): TodayView {
  if (!today.day) {
    return today;
  }
  // eslint-disable-next-line @typescript-eslint/no-unused-vars
  const { pickerMemberId, isMyTurn, canStartWheel, canCloseVote, myPair, memberSpin, vote, ...day } = today.day;
  // An organizer who plays has their own card and partner; the room sees neither.
  const roomVote = vote && { ...vote, myVote: undefined };
  return {
    ...today,
    day: {
      ...day,
      ...(roomVote ? { vote: roomVote } : {}),
      // The room learns that someone was picked, not who: the doors wheel will tell.
      ...(pickerMemberId ? { pickerChosen: true } : {}),
      ...(memberSpin
        ? {
            memberSpin: {
              ...memberSpin,
              candidates: memberSpin.candidates.map(({ displayName, avatar }) => ({
                displayName,
                ...(avatar ? { avatar } : {}),
              })) as typeof memberSpin.candidates,
            },
          }
        : {}),
    },
  };
}
