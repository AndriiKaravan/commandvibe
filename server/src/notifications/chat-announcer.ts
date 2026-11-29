/** Group-wide announcements outside the app (a chat); implemented by the Telegram module. */
export interface ChatAnnouncer {
  dayOpened(groupId: string, dayIndex: number): Promise<void>;
  photosRevealed(groupId: string, dayIndex: number): Promise<void>;
  /** The group's data will be erased in [daysLeft] days. */
  retentionWarning(groupId: string, daysLeft: number): Promise<void>;
  /** The organizer started [name] with the same team; [inviteUrl] joins it. */
  newGame(groupId: string, name: string, inviteUrl: string): Promise<void>;
}

export const CHAT_ANNOUNCER = Symbol('ChatAnnouncer');

/** Sends announcements held over the quiet hours; called from the Scheduler tick. */
export interface ChatQueueRunner {
  flush(now: Date): Promise<void>;
}

export const CHAT_QUEUE_RUNNER = Symbol('ChatQueueRunner');

/** A person's private chat outside the app (Telegram); implemented by the Telegram module. */
export interface PersonalMessenger {
  /** `gone` when the person blocked the bot or deleted the chat. */
  send(chatId: string, text: string, route: string): Promise<'sent' | 'failed' | 'gone'>;
}

export const PERSONAL_MESSENGER = Symbol('PersonalMessenger');
