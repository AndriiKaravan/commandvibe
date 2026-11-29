import { RateLimit } from '../common/rate-limit';
import { Controller, Delete, HttpCode, Param, Post } from '@nestjs/common';
import { CurrentAuth } from '../auth/current-subject.decorator';
import { VerifiedAccess } from '../auth/session.service';
import { IdPipe } from '../common/id.pipe';
import { TelegramDmService } from './telegram-dm.service';

@Controller('groups/:id/me/telegram-dm')
export class TelegramDmController {
  constructor(private readonly dm: TelegramDmService) {}

  @Post()
  @RateLimit('link')
  link(@CurrentAuth() auth: VerifiedAccess, @Param('id', IdPipe) id: string): Promise<{ url: string }> {
    return this.dm.issueLink(auth.subject, id);
  }

  @Delete()
  @HttpCode(204)
  unlink(@CurrentAuth() auth: VerifiedAccess, @Param('id', IdPipe) id: string): Promise<void> {
    return this.dm.unlink(auth.subject, id);
  }
}
