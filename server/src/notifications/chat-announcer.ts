/** Group-wide announcements outside the app (a chat); implemented by the Telegram module. */
export interface ChatAnnouncer {
  dayOpened(groupId: string, dayIndex: number): Promise<void>;
  photosRevealed(groupId: string, dayIndex: number): Promise<void>;
}

export const CHAT_ANNOUNCER = Symbol('ChatAnnouncer');
