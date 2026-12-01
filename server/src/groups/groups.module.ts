import { Module } from '@nestjs/common';
import { FirebaseService } from '../firebase/firebase.service';
import { OrganizerAuthController } from '../organizers/organizer-auth.controller';
import { GroupsController } from './groups.controller';
import { INVITE_LINK_KEY, GroupsService, PUBLIC_APP_URL } from './groups.service';

function inviteLinkKey(): string | undefined {
  const key = process.env.INVITE_LINK_KEY;
  if (key && key.length >= 32) {
    return key;
  }
  if (process.env.STORAGE === 'firestore' || process.env.K_SERVICE) {
    // Without the key every restart would break the printed codes.
    throw new Error('INVITE_LINK_KEY (>= 32 chars) is required outside local runs');
  }
  return undefined;
}

@Module({
  controllers: [OrganizerAuthController, GroupsController],
  providers: [
    FirebaseService,
    GroupsService,
    { provide: PUBLIC_APP_URL, useValue: process.env.PUBLIC_APP_URL ?? 'http://localhost:8080' },
    { provide: INVITE_LINK_KEY, useFactory: inviteLinkKey },
  ],
  exports: [GroupsService, PUBLIC_APP_URL, FirebaseService],
})
export class GroupsModule {}
