import { Module } from '@nestjs/common';
import { GroupsModule } from '../groups/groups.module';
import { PhotosModule } from '../photos/photos.module';
import { PhotosService } from '../photos/photos.service';
import { GroupRealtimeModule } from '../realtime/group-realtime.module';
import { RealtimeMemberEvents } from '../realtime/realtime-access';
import { InvitePageController } from './invite-page.controller';
import { JoinController } from './join.controller';
import { MembersController } from './members.controller';
import { AvatarPhotoController } from './avatar-photo.controller';
import { AvatarPhotoService } from './avatar-photo.service';
import { MEMBER_DATA_CLEANUP, MEMBER_EVENTS, MembersService } from './members.service';
import { TelegramAuthController } from './telegram-auth.controller';
import { PinService } from './pin.service';
import { AccountRelease } from './account-release';

@Module({
  imports: [GroupsModule, GroupRealtimeModule, PhotosModule],
  controllers: [AvatarPhotoController, JoinController, MembersController, InvitePageController, TelegramAuthController],
  providers: [
    AccountRelease,
    AvatarPhotoService,
    MembersService,
    PinService,
    { provide: MEMBER_EVENTS, useExisting: RealtimeMemberEvents },
    { provide: MEMBER_DATA_CLEANUP, useExisting: PhotosService },
  ],
  exports: [MembersService],
})
export class MembersModule {}
