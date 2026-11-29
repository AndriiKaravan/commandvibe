import { Module } from '@nestjs/common';
import { GroupsModule } from '../groups/groups.module';
import { PhotosModule } from '../photos/photos.module';
import { PointsModule } from '../points/points.module';
import { ExportController } from './export.controller';
import { ExportService } from './export.service';

@Module({
  imports: [GroupsModule, PhotosModule, PointsModule],
  controllers: [ExportController],
  providers: [ExportService],
})
export class ExportModule {}
