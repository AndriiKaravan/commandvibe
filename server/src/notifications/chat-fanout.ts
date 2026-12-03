import { Inject, Injectable, Logger, Optional } from '@nestjs/common';
import { ChatAnnouncer, ChatQueueRunner } from './chat-announcer';

/** Each chat destination of the group news: the Telegram chat, the Slack or Teams webhook. */
export const CHAT_DESTINATIONS = Symbol('ChatDestinations');

type Destination = ChatAnnouncer & ChatQueueRunner;

/** Gives every piece of group news to each chat; one failing chat never stops the others. */
@Injectable()
export class ChatFanout implements ChatAnnouncer, ChatQueueRunner {
  private readonly log = new Logger(ChatFanout.name);

  constructor(@Optional() @Inject(CHAT_DESTINATIONS) private readonly destinations: (Destination | null)[] = []) {}

  dayOpened(groupId: string, dayIndex: number): Promise<void> {
    return this.each((chat) => chat.dayOpened(groupId, dayIndex));
  }

  photosRevealed(groupId: string, dayIndex: number): Promise<void> {
    return this.each((chat) => chat.photosRevealed(groupId, dayIndex));
  }

  retentionWarning(groupId: string, daysLeft: number): Promise<void> {
    return this.each((chat) => chat.retentionWarning(groupId, daysLeft));
  }

  newGame(groupId: string, name: string, inviteUrl: string): Promise<void> {
    return this.each((chat) => chat.newGame(groupId, name, inviteUrl));
  }

  flush(now: Date): Promise<void> {
    return this.each((chat) => chat.flush(now));
  }

  private async each(work: (chat: Destination) => Promise<void>): Promise<void> {
    for (const chat of this.destinations) {
      if (!chat) {
        continue;
      }
      try {
        await work(chat);
      } catch (error) {
        this.log.warn(`chat news failed: ${error instanceof Error ? error.name : 'unknown'}`);
      }
    }
  }
}
