import { Body, Controller, Inject, Module, Post } from '@nestjs/common';
import { CLOCK, SessionService } from '../auth/session.service';
import { Public } from '../common/public.decorator';
import { ORGANIZERS, OrganizerRepository } from '../data/repositories';
import { CalendarService } from '../game/calendar.service';
import { GameModule } from '../game/game.module';
import { GroupsModule } from '../groups/groups.module';
import { GroupsService } from '../groups/groups.service';

/** Seeds a group for app integration tests; mounted only when NODE_ENV=test. */
@Controller('test')
class TestSeedController {
  constructor(
    private readonly groups: GroupsService,
    private readonly calendar: CalendarService,
    @Inject(ORGANIZERS) private readonly organizers: OrganizerRepository,
    @Inject(CLOCK) private readonly now: () => Date,
    private readonly sessions: SessionService,
  ) {}

  @Public()
  @Post('seed-group')
  async seed(
    @Body()
    body: {
      name?: string;
      approveNew?: boolean;
      game?: { mode?: 'auto' | 'roulette' | 'vote'; openTime?: string };
      organizerSession?: boolean;
      /** Seeds one more group for an organizer created by an earlier call. */
      organizerUid?: string;
    },
  ): Promise<{
    groupId: string;
    token: string;
    organizer?: { accessToken: string; refreshToken: string; expiresAt: number };
    organizerUid: string;
  }> {
    const uid = body?.organizerUid ?? `seed-${Date.now().toString(36)}`;
    await this.organizers.upsert({ uid, email: `${uid}@example.test`, displayName: 'Seed', createdAt: this.now() });
    const { group, inviteUrl } = await this.groups.create(uid, {
      name: body?.name ?? 'Test group',
      timezone: 'Europe/Kyiv',
      playsToo: false,
      approveNew: body?.approveNew === true,
    });
    if (body?.game) {
      // Day 0 opens at local midnight today, so a test sees the game running at once.
      await this.calendar.configure(uid, group.id, {
        startDate: new Intl.DateTimeFormat('en-CA', { timeZone: group.timezone }).format(this.now()),
        days: 7,
        // A test of a timed mode (vote ends at 10:00) picks an open time that makes its window still open.
        openTime: body.game.openTime ?? '00:00',
        mode: body.game.mode ?? 'auto',
        categories: ['home'],
      });
    }
    const token = inviteUrl.split('/j/')[1];
    if (body?.organizerSession) {
      const issued = await this.sessions.issue({ kind: 'organizer', id: uid }, 'e2e');
      return { groupId: group.id, token, organizer: issued, organizerUid: uid };
    }
    return { groupId: group.id, token, organizerUid: uid };
  }
}

@Module({ imports: [GroupsModule, GameModule], controllers: [TestSeedController] })
export class TestSeedModule {}
