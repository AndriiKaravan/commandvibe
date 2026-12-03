import { Inject, Injectable, Logger } from '@nestjs/common';
import { CLOCK } from '../auth/session.service';
import { Group, Language, languageOf } from '../data/models';
import { GROUPS, GroupRepository } from '../data/repositories';
import { PUBLIC_APP_URL } from '../groups/groups.service';
import { ChatAnnouncer } from '../notifications/chat-announcer';
import { ChatNews, chatTexts, telegramLine } from '../notifications/chat-texts';
import { inQuietHours, nextMorning } from '../notifications/quiet-hours';
import { ChatSendResult, TelegramApi } from './telegram-api';
import { TELEGRAM_API } from './telegram-tokens';

/** Writes the group-wide news to the group's Telegram chat; never throws into the game. */
@Injectable()
export class TelegramAnnouncer implements ChatAnnouncer {
  private readonly log = new Logger(TelegramAnnouncer.name);

  constructor(
    @Inject(GROUPS) private readonly groups: GroupRepository,
    @Inject(TELEGRAM_API) private readonly api: TelegramApi,
    @Inject(CLOCK) private readonly clock: () => Date,
    @Inject(PUBLIC_APP_URL) private readonly appUrl: string,
  ) {}

  dayOpened(groupId: string, dayIndex: number): Promise<void> {
    return this.say(groupId, (language) => chatTexts.dayOpened(language, dayIndex, this.appUrl));
  }

  photosRevealed(groupId: string, dayIndex: number): Promise<void> {
    return this.say(groupId, (language) => chatTexts.photosRevealed(language, dayIndex, this.appUrl));
  }

  retentionWarning(groupId: string, daysLeft: number): Promise<void> {
    return this.say(groupId, (language) => chatTexts.retentionWarning(language, daysLeft, this.appUrl));
  }

  newGame(groupId: string, name: string, inviteUrl: string): Promise<void> {
    return this.say(groupId, (language) => chatTexts.newGame(language, name, inviteUrl));
  }

  /** Sends the messages held overnight once their morning came; called from the Scheduler tick. */
  async flush(now: Date): Promise<void> {
    for (const group of await this.groups.listChatDue(now)) {
      try {
        await this.groups.update(group.id, { chatQueue: undefined });
        let chatId = group.telegramChatId;
        for (const text of group.chatQueue?.texts ?? []) {
          if (!chatId) {
            break;
          }
          chatId = await this.deliver(group.id, chatId, text);
        }
      } catch (error) {
        this.log.warn(`held chat messages failed: ${error instanceof Error ? error.name : 'unknown'}`);
      }
    }
  }

  private async say(groupId: string, news: (language: Language) => ChatNews): Promise<void> {
    try {
      const group = await this.groups.get(groupId);
      if (!group?.telegramChatId) {
        return;
      }
      const now = this.clock();
      if (inQuietHours(now, group.timezone)) {
        await this.hold(group, telegramLine(news(languageOf(group))), now);
        return;
      }
      await this.deliver(group.id, group.telegramChatId, telegramLine(news(languageOf(group))));
    } catch (error) {
      this.log.warn(`chat announcement failed: ${error instanceof Error ? error.name : 'unknown'}`);
    }
  }

  /**
   * Sends one message and keeps the link true to what Telegram said: a supergroup's new id is
   * followed once, a chat the bot lost is unlinked so the organizer sees it. Returns the chat to
   * use next, or undefined once there is none.
   */
  private async deliver(groupId: string, chatId: string, text: string): Promise<string | undefined> {
    const result: ChatSendResult = await this.api.sendMessage(chatId, text);
    if (typeof result === 'object') {
      await this.groups.update(groupId, { telegramChatId: result.migratedTo });
      const retried = await this.api.sendMessage(result.migratedTo, text);
      return retried === 'gone' ? this.unlink(groupId) : result.migratedTo;
    }
    return result === 'gone' ? this.unlink(groupId) : chatId;
  }

  private async unlink(groupId: string): Promise<undefined> {
    await this.groups.update(groupId, {
      telegramChatId: undefined,
      telegramLostAt: this.clock(),
      chatQueue: undefined,
    });
    return undefined;
  }

  private async hold(group: Group, text: string, now: Date): Promise<void> {
    const texts = [...(group.chatQueue?.texts ?? []), text].slice(-maxHeld);
    await this.groups.update(group.id, {
      chatQueue: { sendAt: group.chatQueue?.sendAt ?? nextMorning(now, group.timezone), texts },
    });
  }
}

/** A night can hold only a few announcements; the cap keeps a stuck group from growing its record. */
const maxHeld = 10;
