import { Controller, Delete, HttpCode, Param, Post } from '@nestjs/common';
import { CurrentAuth } from '../auth/current-subject.decorator';
import { VerifiedAccess } from '../auth/session.service';
import { IdPipe } from '../common/id.pipe';
import { organizerUid } from '../groups/groups.controller';
import { RetentionService } from './retention.service';

@Controller()
export class RetentionController {
  constructor(private readonly retention: RetentionService) {}

  /** Organizer: schedules the group's erasure a day ahead; the group stays usable until then. */
  @Post('groups/:id/deletion')
  async request(
    @CurrentAuth() auth: VerifiedAccess,
    @Param('id', IdPipe) groupId: string,
  ): Promise<{ executeAt: string }> {
    const { executeAt } = await this.retention.requestDeletion(organizerUid(auth), groupId);
    return { executeAt: executeAt.toISOString() };
  }

  @Delete('groups/:id/deletion')
  @HttpCode(204)
  async cancel(@CurrentAuth() auth: VerifiedAccess, @Param('id', IdPipe) groupId: string): Promise<void> {
    await this.retention.cancelDeletion(organizerUid(auth), groupId);
  }

  /** Organizer: erases the account and every group it owns, at once. */
  @Delete('me/account')
  @HttpCode(204)
  async deleteAccount(@CurrentAuth() auth: VerifiedAccess): Promise<void> {
    await this.retention.deleteAccount(organizerUid(auth));
  }
}
