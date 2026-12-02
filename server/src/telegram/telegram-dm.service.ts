import { ForbiddenException, Inject, Injectable, NotFoundException } from '@nestjs/common';
import { randomBytes } from 'node:crypto';
import { CLOCK } from '../auth/session.service';
import { hashToken, safeEqual } from '../common/tokens';
import { Member, SessionSubject } from '../data/models';
import { MEMBERS, MemberRepository } from '../data/repositories';
import { GroupsService } from '../groups/groups.service';
import { PersonalMessenger } from '../notifications/chat-announcer';
import { PUBLIC_APP_URL } from '../groups/groups.service';
import { TelegramApi } from './telegram-api';
import { TELEGRAM_API, TELEGRAM_BOT_USERNAME, miniAppName } from './telegram-tokens';

/** How long the "write to me" link stays usable. */
const linkLifeMs = 60 * 60 * 1000;

/** `d_<groupId>_<memberId>_<secret>`: fits Telegram's 64-character start parameter. */
const startPattern = /^d_([a-f0-9]{1,24})_([a-f0-9]{1,24})_([A-Za-z0-9_-]{16})$/;

/**
 * Personal news in the member's private chat with the bot, by the member's choice: the app hands
 * out a one-time link, the member presses Start, the bot remembers that chat.
 */
@Injectable()
export class TelegramDmService implements PersonalMessenger {
  constructor(
    @Inject(MEMBERS) private readonly members: MemberRepository,
    @Inject(CLOCK) private readonly clock: () => Date,
    @Inject(TELEGRAM_API) private readonly api: TelegramApi,
    @Inject(TELEGRAM_BOT_USERNAME) private readonly botName: string | undefined,
    @Inject(PUBLIC_APP_URL) private readonly appUrl: string,
    private readonly groups: GroupsService,
  ) {}

  async issueLink(subject: SessionSubject, groupId: string): Promise<{ url: string }> {
    if (!this.botName) {
      throw new NotFoundException('telegram_off');
    }
    const member = await this.memberOf(subject, groupId);
    const secret = randomBytes(12).toString('base64url');
    await this.members.update(groupId, member.id, {
      telegramDmLink: { secretHash: hashToken(secret), expiresAt: new Date(this.clock().getTime() + linkLifeMs) },
    });
    return { url: `https://t.me/${this.botName}?start=d_${groupId}_${member.id}_${secret}` };
  }

  async unlink(subject: SessionSubject, groupId: string): Promise<void> {
    const member = await this.memberOf(subject, groupId);
    await this.members.update(groupId, member.id, { telegramDm: undefined, telegramDmLink: undefined });
  }

  /** The Start pressed in a private chat; true when it linked the chat. */
  async connect(startParam: string, chatId: string): Promise<boolean> {
    const parsed = startPattern.exec(startParam);
    if (!parsed) {
      return false;
    }
    const [, groupId, memberId, secret] = parsed;
    const member = await this.members.get(groupId, memberId);
    const link = member?.telegramDmLink;
    if (
      member?.status !== 'active' ||
      !link ||
      link.expiresAt.getTime() <= this.clock().getTime() ||
      !safeEqual(link.secretHash, hashToken(secret))
    ) {
      return false;
    }
    await this.members.update(groupId, memberId, {
      telegramDm: { chatId, linkedAt: this.clock() },
      telegramDmLink: undefined,
    });
    return true;
  }

  /**
   * Points at the Mini App, not at the site: Telegram's own browser has no session, while the Mini App
   * signs the person in. The invite token rides along as `startapp`, which is what the sign-in needs.
   */
  async send(chatId: string, text: string, route: string): Promise<'sent' | 'failed' | 'gone'> {
    const result = this.botName
      ? await this.api.sendMessage(chatId, text, { button: await this.openButton(route) })
      : await this.api.sendMessage(chatId, `${text}\n${this.appUrl}${route}`);
    return typeof result === 'object' ? 'failed' : result;
  }

  private async openButton(route: string): Promise<{ text: string; url: string }> {
    const groupId = /^\/g\/([a-f0-9]+)(?:\/|$)/.exec(route)?.[1];
    const token = groupId ? await this.groups.openInviteToken(groupId) : undefined;
    const base = `https://t.me/${this.botName}/${miniAppName}`;
    return { text: 'Відкрити гру · Open the game', url: token ? `${base}?startapp=${token}` : base };
  }

  private async memberOf(subject: SessionSubject, groupId: string): Promise<Member> {
    await this.groups.getFor(subject, groupId);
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
