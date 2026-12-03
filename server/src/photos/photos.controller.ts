import { RateLimit } from '../common/rate-limit';
import {
  BadRequestException,
  Body,
  Controller,
  Get,
  HttpCode,
  Param,
  Post,
  Put,
  Query,
  Req,
  Res,
} from '@nestjs/common';
import type { Request, Response } from 'express';
import { CurrentAuth } from '../auth/current-subject.decorator';
import { VerifiedAccess } from '../auth/session.service';
import { DayPipe } from '../common/day.pipe';
import { IdPipe } from '../common/id.pipe';
import { captionFromHeader } from './caption';
import { PhotosService, SubmitOptions } from './photos.service';
import { readPhotoBody } from './read-body';
import { BusyException } from './upload-gate';
import { DaySubmissionsView, SubmissionView } from './views';

@Controller()
export class PhotosController {
  constructor(private readonly photos: PhotosService) {}

  @Post('groups/:id/days/:day/submission')
  @RateLimit('upload')
  create(
    @CurrentAuth() auth: VerifiedAccess,
    @Param('id', IdPipe) id: string,
    @Param('day', new DayPipe()) day: number,
    @Query('source') source: string | undefined,
    @Req() request: Request,
    @Res({ passthrough: true }) response: Response,
  ): Promise<SubmissionView> {
    const caption = captionOf(request);
    return this.guarded(response, () =>
      this.photos.submit(auth.subject, id, day, { mode: 'create', source, ...caption }, () => readPhotoBody(request)),
    );
  }

  @Put('groups/:id/days/:day/submission')
  @RateLimit('upload')
  @HttpCode(200)
  replace(
    @CurrentAuth() auth: VerifiedAccess,
    @Param('id', IdPipe) id: string,
    @Param('day', new DayPipe()) day: number,
    @Query('source') source: string | undefined,
    @Query('replaces') replaces: string | undefined,
    @Req() request: Request,
    @Res({ passthrough: true }) response: Response,
  ): Promise<SubmissionView> {
    const caption = captionOf(request);
    return this.guarded(response, () =>
      this.photos.submit(auth.subject, id, day, { mode: 'replace', source, replaces, ...caption }, () =>
        readPhotoBody(request),
      ),
    );
  }

  @Put('groups/:id/days/:day/submission/caption')
  // Each change makes every member reload their photo lists.
  @RateLimit('write')
  @HttpCode(200)
  setCaption(
    @CurrentAuth() auth: VerifiedAccess,
    @Param('id', IdPipe) id: string,
    @Param('day', new DayPipe()) day: number,
    @Body() body: { caption?: unknown; version?: unknown },
  ): Promise<SubmissionView> {
    return this.photos.setCaption(auth.subject, id, day, body);
  }

  @Get('groups/:id/days/:day/submissions')
  list(
    @CurrentAuth() auth: VerifiedAccess,
    @Param('id', IdPipe) id: string,
    @Param('day', new DayPipe()) day: number,
  ): Promise<DaySubmissionsView> {
    return this.photos.list(auth.subject, id, day);
  }

  @Put('groups/:id/days/:day/submission/final')
  @HttpCode(204)
  async hideFromFinal(
    @CurrentAuth() auth: VerifiedAccess,
    @Param('id', IdPipe) id: string,
    @Param('day', new DayPipe()) day: number,
    @Body() body: { hidden?: unknown },
  ): Promise<void> {
    if (typeof body?.hidden !== 'boolean') {
      throw new BadRequestException('invalid_hidden');
    }
    await this.photos.setHideFromFinal(auth.subject, id, day, body.hidden);
  }

  @Post('groups/:id/days/:day/submissions/:memberId/view')
  @HttpCode(204)
  async view(
    @CurrentAuth() auth: VerifiedAccess,
    @Param('id', IdPipe) id: string,
    @Param('day', new DayPipe()) day: number,
    @Param('memberId', IdPipe) memberId: string,
  ): Promise<void> {
    await this.photos.recordView(auth.subject, id, day, memberId);
  }

  private async guarded<T>(response: Response, work: () => Promise<T>): Promise<T> {
    try {
      return await work();
    } catch (error) {
      if (error instanceof BusyException) {
        response.setHeader('Retry-After', '3');
      }
      throw error;
    }
  }
}

/** Read before the body, so a bad caption is refused without taking the upload. */
function captionOf(request: Request): Pick<SubmitOptions, 'caption'> {
  const text = captionFromHeader(request.headers['x-photo-caption']);
  return text === null ? {} : { caption: { text } };
}
