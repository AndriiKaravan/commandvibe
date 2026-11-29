import { RateLimit } from '../common/rate-limit';
import { Controller, Get, Header, Param, Post, StreamableFile } from '@nestjs/common';
import { CurrentAuth } from '../auth/current-subject.decorator';
import { VerifiedAccess } from '../auth/session.service';
import { IdPipe } from '../common/id.pipe';
import { organizerUid } from '../groups/groups.controller';
import { FinalService, FinalView, HrReport } from './final.service';

@Controller('groups/:id')
export class FinalController {
  constructor(private readonly final: FinalService) {}

  @Get('final')
  view(@CurrentAuth() auth: VerifiedAccess, @Param('id', IdPipe) id: string): Promise<FinalView> {
    return this.final.final(auth.subject, id);
  }

  @Get('final/collage')
  @Header('content-type', 'image/jpeg')
  @Header('cache-control', 'private, max-age=300')
  async collage(@CurrentAuth() auth: VerifiedAccess, @Param('id', IdPipe) id: string): Promise<StreamableFile> {
    return new StreamableFile(await this.final.collage(auth.subject, id));
  }

  @Get('report')
  report(@CurrentAuth() auth: VerifiedAccess, @Param('id', IdPipe) id: string): Promise<HrReport> {
    return this.final.report(organizerUid(auth), id);
  }

  @Get('report.csv')
  @Header('content-type', 'text/csv; charset=utf-8')
  @Header('content-disposition', 'attachment; filename="commandvibe-report.csv"')
  reportCsv(@CurrentAuth() auth: VerifiedAccess, @Param('id', IdPipe) id: string): Promise<string> {
    return this.final.reportCsv(organizerUid(auth), id);
  }

  @Post('final/video')
  @RateLimit('video')
  renderVideo(
    @CurrentAuth() auth: VerifiedAccess,
    @Param('id', IdPipe) id: string,
  ): Promise<{ seconds: number; photos: number; size: number }> {
    return this.final.renderFinalVideo(organizerUid(auth), id);
  }

  @Get('final/video.mp4')
  @Header('content-type', 'video/mp4')
  @Header('content-disposition', 'attachment; filename="commandvibe-final.mp4"')
  @Header('cache-control', 'private, no-store')
  async video(@CurrentAuth() auth: VerifiedAccess, @Param('id', IdPipe) id: string): Promise<StreamableFile> {
    return new StreamableFile(await this.final.finalVideo(organizerUid(auth), id));
  }
}
