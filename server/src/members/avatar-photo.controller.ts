import { RateLimit } from '../common/rate-limit';
import {
  Controller,
  Get,
  Header,
  HttpCode,
  NotFoundException,
  Param,
  Post,
  Put,
  Req,
  StreamableFile,
} from '@nestjs/common';
import type { Request } from 'express';
import { CurrentAuth } from '../auth/current-subject.decorator';
import { VerifiedAccess } from '../auth/session.service';
import { IdPipe } from '../common/id.pipe';
import { Public } from '../common/public.decorator';
import { organizerUid } from '../groups/groups.controller';
import { readPhotoBody } from '../photos/read-body';
import { AvatarPhotoService } from './avatar-photo.service';

@Controller()
export class AvatarPhotoController {
  constructor(private readonly avatars: AvatarPhotoService) {}

  @Put('groups/:id/me/avatar-photo')
  @RateLimit('upload')
  async upload(
    @CurrentAuth() auth: VerifiedAccess,
    @Param('id', IdPipe) id: string,
    @Req() request: Request,
  ): Promise<{ avatar: string }> {
    return this.avatars.upload(auth.subject, id, await readPhotoBody(request));
  }

  @Post('groups/:id/members/:memberId/avatar/reset')
  @HttpCode(204)
  reset(
    @CurrentAuth() auth: VerifiedAccess,
    @Param('id', IdPipe) id: string,
    @Param('memberId', IdPipe) memberId: string,
  ): Promise<void> {
    return this.avatars.reset(organizerUid(auth), id, memberId);
  }

  // Images load without a session; the unguessable file name is the access.
  @Public()
  @Get('avatars/:groupId/:memberId/:file')
  @Header('content-type', 'image/jpeg')
  @Header('cache-control', 'public, max-age=31536000, immutable')
  async file(
    @Param('groupId', IdPipe) groupId: string,
    @Param('memberId', IdPipe) memberId: string,
    @Param('file') file: string,
  ): Promise<StreamableFile> {
    if (!/^[A-Za-z0-9_-]{22}\.jpg$/.test(file)) {
      throw new NotFoundException();
    }
    return new StreamableFile(await this.avatars.file(groupId, memberId, file));
  }
}
