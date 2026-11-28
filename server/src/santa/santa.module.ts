import { Global, Module } from '@nestjs/common';
import { GameModule } from '../game/game.module';
import { GroupsModule } from '../groups/groups.module';
import { NotificationsModule } from '../notifications/notifications.module';
import { SantaController } from './santa.controller';
import { SANTA_RUNNER } from './santa-runner';
import { SantaService } from './santa.service';

// Global so the Scheduler tick in GameModule receives the runner; an @Optional miss is silent.
@Global()
@Module({
  imports: [GroupsModule, GameModule, NotificationsModule],
  controllers: [SantaController],
  providers: [SantaService, { provide: SANTA_RUNNER, useExisting: SantaService }],
  exports: [SANTA_RUNNER],
})
export class SantaModule {}
