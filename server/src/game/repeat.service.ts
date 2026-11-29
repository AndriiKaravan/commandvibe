import { ConflictException, Inject, Injectable, Optional } from '@nestjs/common';
import { GROUPS, GroupRepository, MEMBERS, MemberRepository } from '../data/repositories';
import { GroupWithInvite, GroupsService } from '../groups/groups.service';
import { NOTIFICATION_SINK, NotificationSink } from '../notifications/notification-sink';
import { CalendarService } from './calendar.service';
import { GameEvents } from './game-events';
import { GAME_EVENTS } from './game.tokens';

export interface RepeatInput {
  startDate?: unknown;
  name?: unknown;
}

/**
 * "New game with this team": a fresh group with the finished one's settings and game, and nothing
 * of its people or photos. Players join it themselves; the old group is erased by its own rule.
 */
@Injectable()
export class RepeatService {
  constructor(
    private readonly groupsService: GroupsService,
    private readonly calendar: CalendarService,
    @Inject(GROUPS) private readonly groups: GroupRepository,
    @Inject(MEMBERS) private readonly members: MemberRepository,
    @Inject(GAME_EVENTS) private readonly events: GameEvents,
    @Optional() @Inject(NOTIFICATION_SINK) private readonly notifications?: NotificationSink,
  ) {}

  async repeat(ownerUid: string, groupId: string, input: RepeatInput): Promise<GroupWithInvite> {
    const old = await this.groupsService.owned(ownerUid, groupId);
    if (old.status !== 'finished' || !old.game) {
      throw new ConflictException('not_finished');
    }
    const live = old.nextGame && (await this.groups.get(old.nextGame.groupId));
    if (live && !live.deletion) {
      // A lost response retried, or a second visit to the final: the team must not split in two.
      throw new ConflictException('already_repeated');
    }
    const name = typeof input?.name === 'string' && input.name.trim() ? input.name : old.name;
    const gameInput = { ...old.game, startDate: input?.startDate as string };
    // Checked before the group exists, so a wrong date leaves nothing half made.
    const game = this.calendar.parseGame(gameInput, old);
    const members = await this.members.list(groupId);
    const created = await this.groupsService.create(ownerUid, {
      name,
      timezone: old.timezone,
      playsToo: members.some((m) => m.isOrganizer && m.status === 'active'),
    });
    const settings = { ...old.settings, departments: [...old.settings.departments] };
    await this.groups.update(created.group.id, { settings, repeatOf: groupId });
    await this.calendar.configure(ownerUid, created.group.id, gameInput);
    const group = { ...created.group, settings, game };
    await this.groups.update(groupId, { nextGame: { groupId: group.id, name: group.name } });
    // Open apps of the old group show the join card without waiting for a reload.
    this.events.publish(groupId, 'group.next_game', {});
    const players = members.filter((m) => m.status === 'active' && !m.isOrganizer).map((m) => m.id);
    await this.notifications?.newGame(groupId, group.id, players, group.name, created.inviteUrl);
    return { group, inviteUrl: created.inviteUrl };
  }
}
