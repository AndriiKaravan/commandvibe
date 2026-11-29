import { Inject, Injectable, Logger } from '@nestjs/common';
import { CLOCK } from '../auth/session.service';
import { Group, Language, languageOf } from '../data/models';
import { GROUPS, GroupRepository } from '../data/repositories';
import { addDays, localDate, zonedToUtc } from '../game/game-time';
import { PUBLIC_APP_URL } from '../groups/groups.service';
import { ChatAnnouncer } from '../notifications/chat-announcer';
import { inQuietHours } from '../notifications/quiet-hours';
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
    return this.say(groupId, (url, language) =>
      language === 'en'
        ? `🎯 Day ${dayIndex + 1}: a new task is open! Join in: ${url}`
        : `🎯 День ${dayIndex + 1}: відкрито нове завдання! Заходь: ${url}`,
    );
  }

  photosRevealed(groupId: string, dayIndex: number): Promise<void> {
    return this.say(groupId, (url, language) =>
      language === 'en'
        ? `📸 Day ${dayIndex + 1}: the photos are revealed — see them in the feed: ${url}`
        : `📸 День ${dayIndex + 1}: фото розкрито — дивись у стрічці: ${url}`,
    );
  }

  retentionWarning(groupId: string, daysLeft: number): Promise<void> {
    return this.say(groupId, (_, language) => {
      if (language === 'en') {
        const when = daysLeft === 1 ? 'tomorrow' : `in ${daysLeft} days`;
        return `🗑 This game's data will be deleted ${when}: photos, comments and points.`;
      }
      const when = daysLeft === 1 ? 'завтра' : `через ${daysLeft} днів`;
      return `🗑 Дані цієї гри ${when} буде видалено: фото, коментарі й бали.`;
    });
  }

  newGame(groupId: string, name: string, inviteUrl: string): Promise<void> {
    return this.say(groupId, (_, language) =>
      language === 'en'
        ? `🔁 A new game with this team: «${name}». Join in one tap: ${inviteUrl}`
        : `🔁 Нова гра з цією командою: «${name}». Приєднуйся: ${inviteUrl}`,
    );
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

  private async say(groupId: string, text: (url: string, language: Language) => string): Promise<void> {
    try {
      const group = await this.groups.get(groupId);
      if (!group?.telegramChatId) {
        return;
      }
      const now = this.clock();
      if (inQuietHours(now, group.timezone)) {
        await this.hold(group, text(this.appUrl, languageOf(group)), now);
        return;
      }
      await this.deliver(group.id, group.telegramChatId, text(this.appUrl, languageOf(group)));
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

/** The next 08:00 on the group's clock, when the quiet hours end. */
function nextMorning(now: Date, timeZone: string): Date {
  const today = zonedToUtc(localDate(now, timeZone), '08:00', timeZone);
  return today.getTime() > now.getTime() ? today : zonedToUtc(addDays(localDate(now, timeZone), 1), '08:00', timeZone);
}
