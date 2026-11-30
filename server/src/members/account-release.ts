import { Inject, Injectable, Logger } from '@nestjs/common';
import { MEMBERS, MemberRepository, ORGANIZERS, OrganizerRepository } from '../data/repositories';
import { FirebaseService } from '../firebase/firebase.service';

/**
 * Deletes the Firebase Auth record a member's Google or Apple link created, once nothing uses it:
 * no organizer signs in with it and no member of any group who still plays has it linked.
 */
@Injectable()
export class AccountRelease {
  private readonly log = new Logger(AccountRelease.name);

  constructor(
    @Inject(MEMBERS) private readonly members: MemberRepository,
    @Inject(ORGANIZERS) private readonly organizers: OrganizerRepository,
    private readonly firebase: FirebaseService,
  ) {}

  /** Never throws: the unlink or removal that called it has already happened, and a kept record is the safe side. */
  async release(uid: string | undefined): Promise<void> {
    if (!uid) {
      return;
    }
    try {
      if ((await this.organizers.get(uid)) || (await this.members.accountInUse(uid))) {
        return;
      }
      await this.firebase.deleteUser(uid);
    } catch (error) {
      // The code (e.g. FAILED_PRECONDITION for a missing index) carries nothing personal, unlike the uid.
      const code = (error as { code?: unknown }).code;
      this.log.warn(`account record kept: ${code === undefined ? 'unknown' : String(code)}`);
    }
  }
}
