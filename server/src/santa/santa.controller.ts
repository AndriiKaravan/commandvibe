import { Body, Controller, Delete, Get, HttpCode, Param, Post, Put } from '@nestjs/common';
import { CurrentAuth } from '../auth/current-subject.decorator';
import { VerifiedAccess } from '../auth/session.service';
import { IdPipe } from '../common/id.pipe';
import { organizerUid } from '../groups/groups.controller';
import { SantaService, SantaSetupInput, SantaView } from './santa.service';

@Controller('groups/:id/santa')
export class SantaController {
  constructor(private readonly santa: SantaService) {}

  @Get()
  view(@CurrentAuth() auth: VerifiedAccess, @Param('id', IdPipe) id: string): Promise<SantaView> {
    return this.santa.view(auth.subject, id);
  }

  @Put()
  configure(
    @CurrentAuth() auth: VerifiedAccess,
    @Param('id', IdPipe) id: string,
    @Body() body: SantaSetupInput,
  ): Promise<SantaView> {
    return this.santa.configure(organizerUid(auth), id, body);
  }

  @Delete()
  @HttpCode(204)
  disable(@CurrentAuth() auth: VerifiedAccess, @Param('id', IdPipe) id: string): Promise<void> {
    return this.santa.disable(organizerUid(auth), id);
  }

  @Put('me')
  join(
    @CurrentAuth() auth: VerifiedAccess,
    @Param('id', IdPipe) id: string,
    @Body() body: { wishlist?: unknown },
  ): Promise<SantaView> {
    return this.santa.join(auth.subject, id, body?.wishlist);
  }

  @Delete('me')
  @HttpCode(204)
  leave(@CurrentAuth() auth: VerifiedAccess, @Param('id', IdPipe) id: string): Promise<void> {
    return this.santa.leave(auth.subject, id);
  }

  @Post('draw')
  draw(@CurrentAuth() auth: VerifiedAccess, @Param('id', IdPipe) id: string): Promise<SantaView> {
    return this.santa.drawNow(organizerUid(auth), id);
  }

  @Post('hints')
  async hint(
    @CurrentAuth() auth: VerifiedAccess,
    @Param('id', IdPipe) id: string,
    @Body() body: { text?: unknown },
  ): Promise<{ ok: true }> {
    await this.santa.hint(auth.subject, id, body?.text);
    return { ok: true };
  }
}
