import { Inject, Injectable, Logger } from '@nestjs/common';
import { CLOCK } from '../auth/session.service';
import { GROUPS, GroupRepository } from '../data/repositories';
import { PUBLIC_APP_URL } from '../groups/groups.service';
import { ChatAnnouncer } from '../notifications/chat-announcer';
import { inQuietHours } from '../notifications/quiet-hours';
import { TelegramApi } from './telegram-api';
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
    return this.say(groupId, (url) => `🎯 День ${dayIndex + 1}: відкрито нове завдання! Заходь: ${url}`);
  }

  photosRevealed(groupId: string, dayIndex: number): Promise<void> {
    return this.say(groupId, (url) => `📸 День ${dayIndex + 1}: фото розкрито — дивись у стрічці: ${url}`);
  }

  retentionWarning(groupId: string, daysLeft: number): Promise<void> {
    const when = daysLeft === 1 ? 'завтра' : `через ${daysLeft} днів`;
    return this.say(groupId, () => `🗑 Дані цієї гри ${when} буде видалено: фото, коментарі й бали.`);
  }

  private async say(groupId: string, text: (url: string) => string): Promise<void> {
    try {
      const group = await this.groups.get(groupId);
      if (!group?.telegramChatId || inQuietHours(this.clock(), group.timezone)) {
        return;
      }
      await this.api.sendMessage(group.telegramChatId, text(this.appUrl));
    } catch (error) {
      this.log.warn(`chat announcement failed: ${error instanceof Error ? error.name : 'unknown'}`);
    }
  }
}
