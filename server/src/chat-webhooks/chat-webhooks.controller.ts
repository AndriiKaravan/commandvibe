import { Body, Controller, Delete, Get, HttpCode, Param, Post, Put } from '@nestjs/common';
import { CurrentAuth } from '../auth/current-subject.decorator';
import { VerifiedAccess } from '../auth/session.service';
import { IdPipe } from '../common/id.pipe';
import { RateLimit } from '../common/rate-limit';
import { organizerUid } from '../groups/groups.controller';
import { ChatWebhookView, ChatWebhooksService } from './chat-webhooks.service';

@Controller('groups/:id/chat-webhook')
export class ChatWebhooksController {
  constructor(private readonly webhooks: ChatWebhooksService) {}

  @Get()
  view(@CurrentAuth() auth: VerifiedAccess, @Param('id', IdPipe) groupId: string): Promise<ChatWebhookView> {
    return this.webhooks.view(organizerUid(auth), groupId);
  }

  @Put()
  @RateLimit('link')
  @HttpCode(200)
  set(
    @CurrentAuth() auth: VerifiedAccess,
    @Param('id', IdPipe) groupId: string,
    @Body() body: { kind?: unknown; url?: unknown },
  ): Promise<ChatWebhookView> {
    return this.webhooks.set(organizerUid(auth), groupId, body);
  }

  // Each call posts to the team's channel.
  @Post('test')
  @RateLimit('link')
  @HttpCode(204)
  test(@CurrentAuth() auth: VerifiedAccess, @Param('id', IdPipe) groupId: string): Promise<void> {
    return this.webhooks.test(organizerUid(auth), groupId);
  }

  @Delete()
  @HttpCode(204)
  remove(@CurrentAuth() auth: VerifiedAccess, @Param('id', IdPipe) groupId: string): Promise<void> {
    return this.webhooks.remove(organizerUid(auth), groupId);
  }
}
