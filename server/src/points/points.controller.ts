import { Body, Controller, Get, Inject, Param, Post } from '@nestjs/common';
import { CLOCK } from '../auth/session.service';
import { CurrentAuth } from '../auth/current-subject.decorator';
import { VerifiedAccess } from '../auth/session.service';
import { IdPipe } from '../common/id.pipe';
import { JokersService, JokersView } from './jokers.service';
import { PointsService } from './points.service';
import { PointsJournalView } from './views';

@Controller()
export class PointsController {
  constructor(
    private readonly points: PointsService,
    private readonly jokers: JokersService,
    @Inject(CLOCK) private readonly now: () => Date,
  ) {}

  @Get('groups/:id/points')
  journal(@CurrentAuth() auth: VerifiedAccess, @Param('id', IdPipe) id: string): Promise<PointsJournalView> {
    return this.points.journalFor(auth.subject, id);
  }

  @Get('groups/:id/me/jokers')
  myJokers(@CurrentAuth() auth: VerifiedAccess, @Param('id', IdPipe) id: string): Promise<JokersView> {
    return this.jokers.view(auth.subject, id, this.now());
  }

  @Post('groups/:id/me/jokers')
  useJoker(
    @CurrentAuth() auth: VerifiedAccess,
    @Param('id', IdPipe) id: string,
    @Body() body: unknown,
  ): Promise<JokersView> {
    return this.jokers.use(auth.subject, id, body, this.now());
  }
}
