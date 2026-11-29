import {
  ForbiddenException,
  Inject,
  Injectable,
  NotFoundException,
  UnprocessableEntityException,
} from '@nestjs/common';
import { safeImageInput } from '../photos/image-pipeline';
import { newToken } from '../common/tokens';
import { Member, SessionSubject } from '../data/models';
import { MEMBERS, MemberRepository } from '../data/repositories';
import { GroupsService } from '../groups/groups.service';
import { PHOTO_STORE, PhotoStore } from '../photos/photo-store';

/** The value of `Member.avatar` for an own photo: the public path of its small copy. */
export const photoAvatarPrefix = 'photo:';

const side = 256;

/** Where a member's avatar files live; the group's prefix lets a group erase take them too. */
export const avatarFolder = (groupId: string, memberId: string): string => `groups/${groupId}/avatars/${memberId}/`;

/** The 256 px copy, decoded under the same limits as task photos so a huge upload cannot exhaust the server. */
export async function shrinkAvatar(bytes: Buffer): Promise<Buffer> {
  return safeImageInput(bytes).rotate().resize(side, side, { fit: 'cover' }).jpeg({ quality: 82 }).toBuffer();
}

/**
 * An own photo as avatar: a 256×256 copy without EXIF, under an unguessable address. Images load
 * without a session in the app, so the address is the access; a reset retires it at once.
 */
@Injectable()
export class AvatarPhotoService {
  constructor(
    @Inject(MEMBERS) private readonly members: MemberRepository,
    @Inject(PHOTO_STORE) private readonly store: PhotoStore,
    private readonly groups: GroupsService,
  ) {}

  async upload(subject: SessionSubject, groupId: string, bytes: Buffer): Promise<{ avatar: string }> {
    await this.groups.getFor(subject, groupId);
    const member = await this.playing(subject, groupId);
    let small: Buffer;
    try {
      small = await shrinkAvatar(bytes);
    } catch {
      throw new UnprocessableEntityException('invalid_image');
    }
    const version = newToken();
    await this.store.deletePrefix(avatarFolder(groupId, member.id));
    await this.store.put(`${avatarFolder(groupId, member.id)}${version}.jpg`, small, 'image/jpeg');
    const avatar = `${photoAvatarPrefix}/avatars/${groupId}/${member.id}/${version}.jpg`;
    await this.members.update(groupId, member.id, { avatar });
    return { avatar };
  }

  /** Organizer moderation: takes an unsuitable photo down; the member falls back to initials. */
  async reset(ownerUid: string, groupId: string, memberId: string): Promise<void> {
    await this.groups.owned(ownerUid, groupId);
    const member = await this.members.get(groupId, memberId);
    if (!member) {
      throw new NotFoundException();
    }
    await this.store.deletePrefix(avatarFolder(groupId, memberId));
    await this.members.update(groupId, memberId, { avatar: undefined });
  }

  /** The small copy, only while it is still the member's avatar. */
  async file(groupId: string, memberId: string, fileName: string): Promise<Buffer> {
    const member = await this.members.get(groupId, memberId);
    const expected = `${photoAvatarPrefix}/avatars/${groupId}/${memberId}/${fileName}`;
    const bytes =
      member?.status === 'active' && member.avatar === expected
        ? await this.store.get(`${avatarFolder(groupId, memberId)}${fileName}`)
        : undefined;
    if (!bytes) {
      throw new NotFoundException();
    }
    return bytes;
  }

  private async playing(subject: SessionSubject, groupId: string): Promise<Member> {
    const member =
      subject.kind === 'member'
        ? await this.members.get(groupId, subject.id)
        : (await this.members.list(groupId)).find((m) => m.organizerUid === subject.id);
    if (member?.status !== 'active') {
      throw new ForbiddenException('not_playing');
    }
    return member;
  }
}
