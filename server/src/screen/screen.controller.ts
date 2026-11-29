import { RateLimit } from '../common/rate-limit';
import { Controller, Delete, Get, HttpCode, Param, Post } from '@nestjs/common';
import { CurrentAuth } from '../auth/current-subject.decorator';
import { VerifiedAccess } from '../auth/session.service';
import { IdPipe } from '../common/id.pipe';
import { Public } from '../common/public.decorator';
import { organizerUid } from '../groups/groups.controller';
import { ScreenService, ScreenView } from './screen.service';

@Controller()
export class ScreenController {
  constructor(private readonly screen: ScreenService) {}

  @Post('groups/:id/screen')
  @RateLimit('link')
  issue(@CurrentAuth() auth: VerifiedAccess, @Param('id', IdPipe) id: string): Promise<{ url: string }> {
    return this.screen.issue(organizerUid(auth), id);
  }

  @Delete('groups/:id/screen')
  @HttpCode(204)
  revoke(@CurrentAuth() auth: VerifiedAccess, @Param('id', IdPipe) id: string): Promise<void> {
    return this.screen.revoke(organizerUid(auth), id);
  }

  // The TV has no session: the link's secret is the whole access, and it only reads.
  @Public()
  @Get('screen/:token')
  view(@Param('token') token: string): Promise<ScreenView> {
    return this.screen.view(token);
  }
}
