import { Module } from '@nestjs/common';
import { CommentsModule } from '../comments/comments.module';
import { GroupsModule } from '../groups/groups.module';
import { PhotosModule } from '../photos/photos.module';
import { ReportsController } from './reports.controller';
import { ReportsService } from './reports.service';

@Module({
  imports: [GroupsModule, PhotosModule, CommentsModule],
  controllers: [ReportsController],
  providers: [ReportsService],
})
export class ReportsModule {}
