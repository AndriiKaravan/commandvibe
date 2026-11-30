import { Global, Module } from '@nestjs/common';
import { RealtimeGameEvents } from '../game/game-events';
import { FinalModule } from '../final/final.module';
import { GroupsModule } from '../groups/groups.module';
import { AccountRelease } from '../members/account-release';
import { MEMBER_EVENTS } from '../members/members.service';
import { PhotosModule } from '../photos/photos.module';
import { GroupRealtimeModule } from '../realtime/group-realtime.module';
import { RealtimeMemberEvents } from '../realtime/realtime-access';
import { RetentionController } from './retention.controller';
import { RETENTION_RUNNER } from './retention-runner';
import { RetentionService } from './retention.service';

// Global so the Scheduler tick in GameModule receives the runner; an @Optional miss is silent.
@Global()
@Module({
  imports: [GroupsModule, PhotosModule, GroupRealtimeModule, FinalModule],
  controllers: [RetentionController],
  providers: [
    AccountRelease,
    RetentionService,
    RealtimeGameEvents,
    { provide: MEMBER_EVENTS, useExisting: RealtimeMemberEvents },
    { provide: RETENTION_RUNNER, useExisting: RetentionService },
  ],
  exports: [RETENTION_RUNNER],
})
export class RetentionModule {}
