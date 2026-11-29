import { Controller, Get, Header, Param, StreamableFile } from '@nestjs/common';
import { CurrentAuth } from '../auth/current-subject.decorator';
import { VerifiedAccess } from '../auth/session.service';
import { IdPipe } from '../common/id.pipe';
import { ExportService } from './export.service';

@Controller('groups/:id/me/export')
export class ExportController {
  constructor(private readonly exporter: ExportService) {}

  @Get()
  @Header('content-type', 'application/zip')
  @Header('content-disposition', 'attachment; filename="commandvibe-my-data.zip"')
  async export(@CurrentAuth() auth: VerifiedAccess, @Param('id', IdPipe) id: string): Promise<StreamableFile> {
    return new StreamableFile(await this.exporter.export(auth.subject, id));
  }
}
