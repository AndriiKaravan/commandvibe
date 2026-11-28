import { Inject, Injectable } from '@nestjs/common';
import { CLOCK } from '../auth/session.service';
import { GROUPS, GroupRepository } from '../data/repositories';
import { GroupsService } from '../groups/groups.service';
import { hashLinkSecret, linkCodeOf, newLinkSecret, parseLinkCode, secretMatches } from './link-code';

const codeLifetimeMs = 15 * 60 * 1000;

/** Connects a Telegram group chat to a game group with a short one-time code. */
@Injectable()
export class TelegramLinkService {
  constructor(
    private readonly groupsService: GroupsService,
    @Inject(GROUPS) private readonly groups: GroupRepository,
    @Inject(CLOCK) private readonly clock: () => Date,
  ) {}

  /** A fresh code for the owner to send in the chat; an earlier unused one stops working. */
  async issueCode(ownerUid: string, groupId: string): Promise<{ code: string; expiresAt: string }> {
    await this.groupsService.owned(ownerUid, groupId);
    const secret = newLinkSecret();
    const expiresAt = new Date(this.clock().getTime() + codeLifetimeMs);
    await this.groups.update(groupId, { telegramLink: { secretHash: hashLinkSecret(secret), expiresAt } });
    return { code: linkCodeOf(groupId, secret), expiresAt: expiresAt.toISOString() };
  }

  /** True when [code] was valid and the chat is now linked; a code works once. */
  async connect(code: string, chatId: string): Promise<boolean> {
    const parsed = parseLinkCode(code);
    const group = parsed ? await this.groups.get(parsed.groupId) : undefined;
    const link = group?.telegramLink;
    if (!parsed || !group || !link) {
      return false;
    }
    if (link.expiresAt.getTime() < this.clock().getTime() || !secretMatches(parsed.secret, link.secretHash)) {
      return false;
    }
    await this.groups.update(group.id, { telegramChatId: chatId, telegramLink: undefined });
    return true;
  }

  async unlink(ownerUid: string, groupId: string): Promise<void> {
    await this.groupsService.owned(ownerUid, groupId);
    await this.groups.update(groupId, { telegramChatId: undefined, telegramLink: undefined });
  }
}
