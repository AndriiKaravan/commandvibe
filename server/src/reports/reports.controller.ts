import { Body, Controller, Delete, Get, HttpCode, Param, Post, Put } from '@nestjs/common';
import { CurrentAuth } from '../auth/current-subject.decorator';
import { VerifiedAccess } from '../auth/session.service';
import { DayPipe } from '../common/day.pipe';
import { IdPipe } from '../common/id.pipe';
import { RateLimit } from '../common/rate-limit';
import { ReportsService } from './reports.service';

@Controller('groups/:id')
export class ReportsController {
  constructor(private readonly reports: ReportsService) {}

  @Post('days/:day/submissions/:memberId/comments/:commentId/complaints')
  @RateLimit('complaint')
  @HttpCode(204)
  async reportComment(
    @CurrentAuth() auth: VerifiedAccess,
    @Param('id', IdPipe) id: string,
    @Param('day', new DayPipe()) day: number,
    @Param('memberId', IdPipe) memberId: string,
    @Param('commentId', IdPipe) commentId: string,
    @Body() body: { reason?: unknown },
  ): Promise<void> {
    await this.reports.reportComment(auth.subject, id, day, memberId, commentId, body?.reason);
  }

  @Get('blocks')
  blocked(@CurrentAuth() auth: VerifiedAccess, @Param('id', IdPipe) id: string): Promise<{ memberIds: string[] }> {
    return this.reports.blocked(auth.subject, id);
  }

  @Put('blocks/:memberId')
  @RateLimit('complaint')
  @HttpCode(204)
  async block(
    @CurrentAuth() auth: VerifiedAccess,
    @Param('id', IdPipe) id: string,
    @Param('memberId', IdPipe) memberId: string,
  ): Promise<void> {
    await this.reports.block(auth.subject, id, memberId);
  }

  @Delete('blocks/:memberId')
  @HttpCode(204)
  async unblock(
    @CurrentAuth() auth: VerifiedAccess,
    @Param('id', IdPipe) id: string,
    @Param('memberId', IdPipe) memberId: string,
  ): Promise<void> {
    await this.reports.unblock(auth.subject, id, memberId);
  }
}
