import { RateLimit } from '../common/rate-limit';
import { Controller, Delete, HttpCode, NotFoundException, Param, Post } from '@nestjs/common';
import { CurrentAuth } from '../auth/current-subject.decorator';
import { VerifiedAccess } from '../auth/session.service';
import { IdPipe } from '../common/id.pipe';
import { organizerUid } from '../groups/groups.controller';
import { TelegramLinkService } from './telegram-link.service';
import { TelegramVerifier } from './telegram-verifier';

@Controller('groups/:id/telegram')
export class TelegramOwnerController {
  constructor(
    private readonly links: TelegramLinkService,
    private readonly telegram: TelegramVerifier,
  ) {}

  @Post('link-code')
  @RateLimit('link')
  async linkCode(
    @CurrentAuth() auth: VerifiedAccess,
    @Param('id', IdPipe) groupId: string,
  ): Promise<{ code: string; expiresAt: string }> {
    if (!this.telegram.enabled) {
      throw new NotFoundException();
    }
    return this.links.issueCode(organizerUid(auth), groupId);
  }

  @Delete()
  @HttpCode(204)
  async unlink(@CurrentAuth() auth: VerifiedAccess, @Param('id', IdPipe) groupId: string): Promise<void> {
    await this.links.unlink(organizerUid(auth), groupId);
  }
}
