import { Module } from '@nestjs/common';
import { GameModule } from '../game/game.module';
import { GroupsModule } from '../groups/groups.module';
import { PhotosModule } from '../photos/photos.module';
import { ProgressModule } from '../progress/progress.module';
import { StandingsModule } from '../standings/standings.module';
import { ScreenController } from './screen.controller';
import { ScreenService } from './screen.service';

@Module({
  imports: [GroupsModule, GameModule, ProgressModule, StandingsModule, PhotosModule],
  controllers: [ScreenController],
  providers: [ScreenService],
})
export class ScreenModule {}
