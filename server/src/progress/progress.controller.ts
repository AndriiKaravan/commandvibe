import { Controller, Get, Param, Post } from '@nestjs/common';
import { CurrentAuth } from '../auth/current-subject.decorator';
import { VerifiedAccess } from '../auth/session.service';
import { IdPipe } from '../common/id.pipe';
import { NudgeService } from './nudge.service';
import { ProgressService } from './progress.service';
import { ProgressView } from './views';

@Controller()
export class ProgressController {
  constructor(
    private readonly progress: ProgressService,
    private readonly nudges: NudgeService,
  ) {}

  @Get('groups/:id/progress')
  view(@CurrentAuth() auth: VerifiedAccess, @Param('id', IdPipe) id: string): Promise<ProgressView> {
    return this.progress.progressFor(auth.subject, id);
  }

  @Post('groups/:id/nudge')
  nudge(@CurrentAuth() auth: VerifiedAccess, @Param('id', IdPipe) id: string): Promise<{ nudged: number }> {
    return this.nudges.nudge(auth.subject, id);
  }
}
