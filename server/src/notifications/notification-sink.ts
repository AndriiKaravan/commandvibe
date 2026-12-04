/** What game events tell the notification list; implemented by NotificationSources. */
export interface NotificationSink {
  dayOpened(groupId: string, dayIndex: number): Promise<void>;
  photosRevealed(groupId: string, dayIndex: number): Promise<void>;
  myTurn(groupId: string, dayIndex: number, memberId: string): Promise<void>;
  comment(
    groupId: string,
    dayIndex: number,
    photoAuthorId: string,
    commenterId: string,
    commentId: string,
  ): Promise<void>;
  likes(groupId: string, dayIndex: number, photoAuthorId: string): Promise<void>;
  pendingMember(groupId: string, memberId: string): Promise<void>;
  complaint(groupId: string, dayIndex: number, photoAuthorId: string): Promise<void>;
  /** A comment report or a block reaches the organizer as a complaint; [reportId] keeps it to one entry. */
  report(groupId: string, reportId: string, targetMemberId: string, openedAt: Date): Promise<void>;
  /** Anonymous nudge for the day; the key keeps it to one per person a day. */
  nudge(groupId: string, dayIndex: number, memberIds: string[]): Promise<void>;
  /** Every participant learns the names were drawn. */
  santaDrawn(groupId: string, memberIds: string[]): Promise<void>;
  /** The receiver gets the [index]th hint of their giver; nothing about the giver is passed on. */
  santaHint(groupId: string, receiverId: string, index: number): Promise<void>;
  /** The organizer learns the draw date came with too few participants. */
  santaTooFew(groupId: string, at: Date): Promise<void>;
  /** The remaining [memberIds] and the organizer learn Santa was called off; nobody who left is named. */
  santaCancelled(groupId: string, memberIds: string[], drawnAt: Date): Promise<void>;
  /** The old group's players hear of the next game in the app and, through [inviteUrl], in the chat. */
  newGame(groupId: string, nextGroupId: string, memberIds: string[], name: string, inviteUrl: string): Promise<void>;
  /** True when a new reminder entry was made. */
  reminder(groupId: string, dayIndex: number, memberId: string): Promise<boolean>;
}

/** Runs the evening reminders; called from the Scheduler tick. */
export interface ReminderRunner {
  run(now: Date): Promise<number>;
}

export const REMINDER_RUNNER = Symbol('ReminderRunner');

export const NOTIFICATION_SINK = Symbol('NotificationSink');
