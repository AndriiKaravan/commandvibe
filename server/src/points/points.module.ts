import { Module } from '@nestjs/common';
import { GameModule } from '../game/game.module';
import { GroupsModule } from '../groups/groups.module';
import { PhotosModule } from '../photos/photos.module';
import { PointsController } from './points.controller';
import { JokersService } from './jokers.service';
import { PointsService } from './points.service';

@Module({
  imports: [GroupsModule, PhotosModule, GameModule],
  controllers: [PointsController],
  providers: [PointsService, JokersService],
  exports: [PointsService],
})
export class PointsModule {}
