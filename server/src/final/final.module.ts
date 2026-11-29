import { Module } from '@nestjs/common';
import { GroupsModule } from '../groups/groups.module';
import { PointsModule } from '../points/points.module';
import { FinalController } from './final.controller';
import { FinalService } from './final.service';

@Module({
  imports: [GroupsModule, PointsModule],
  controllers: [FinalController],
  providers: [FinalService],
  exports: [FinalService],
})
export class FinalModule {}
