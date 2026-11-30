import { Inject, Injectable, Logger, Optional } from '@nestjs/common';
import { CLOCK } from '../auth/session.service';
import { Language, Notification, NotificationKind, languageOf } from '../data/models';
import {
  GROUPS,
  GroupRepository,
  MEMBERS,
  MemberRepository,
  NOTIFICATIONS,
  NotificationRepository,
} from '../data/repositories';
import { PushService } from '../shared/push';
import { maxNotificationsPerMember } from './notification-kinds';
import { NotificationDelivery } from './notification-sources';
import { PERSONAL_MESSENGER, PersonalMessenger } from './chat-announcer';
import { accountIdsOfMember } from './push-account';
import { categoryOf, prefsOf } from './preferences';
import { inQuietHours, localDayStart } from './quiet-hours';

/** Impersonal pushes a person may get per local day; personal kinds are exempt. */
export const dailyPushCap = 3;

const personalKinds: readonly NotificationKind[] = [
  'my_turn',
  'complaint',
  'pending_member',
  'retention_warning',
  'santa_drawn',
  'santa_hint',
  'santa_too_few',
  'santa_cancelled',
];

/** What goes to a private chat: news about the person, never group-wide traffic. */
const privateChatKinds: readonly NotificationKind[] = [
  'my_turn',
  'reminder',
  'nudge',
  'santa_drawn',
  'santa_hint',
  'santa_cancelled',
];

type Page = 'today' | 'feed' | 'me' | 'panel?tab=members' | 'panel?tab=settings' | 'complaints';

const texts: Partial<Record<NotificationKind, { uk: string; en: string; page: Page }>> = {
  day_opened: { uk: 'Відкрито нове завдання дня', en: "Today's task is open", page: 'today' },
  my_turn: { uk: 'Твоя черга обирати завдання', en: 'Your turn to pick the task', page: 'today' },
  reminder: { uk: 'Сьогодні ще чекає завдання', en: "Today's task is still waiting", page: 'today' },
  comment: { uk: 'Новий коментар до твого фото', en: 'A new comment on your photo', page: 'feed' },
  pending_member: {
    uk: 'Новий учасник чекає підтвердження',
    en: 'A new player is waiting for approval',
    page: 'panel?tab=members',
  },
  complaint: { uk: 'Є скарга на фото', en: 'A photo was reported', page: 'complaints' },
  retention_warning: {
    uk: 'Дані групи скоро буде видалено',
    en: "The group's data will be deleted soon",
    page: 'panel?tab=settings',
  },
  nudge: {
    uk: 'Тебе штурхнули: завдання дня ще чекає',
    en: "Someone nudged you: today's task is waiting",
    page: 'today',
  },
  santa_drawn: { uk: 'Тайний Санта: дізнайся, кому даруєш', en: 'Secret Santa: see who you give to', page: 'me' },
  santa_hint: { uk: 'Твій Тайний Санта надіслав підказку', en: 'Your Secret Santa sent a hint', page: 'me' },
  new_game: {
    uk: 'Організатор запустив нову гру з вашою командою — приєднуйся',
    en: 'The organizer started a new game with your team — join in',
    page: 'today',
  },
  santa_too_few: {
    uk: 'Тайний Санта: замало учасників для жеребкування',
    en: 'Secret Santa: too few people for the draw',
    page: 'me',
  },
  santa_cancelled: {
    uk: 'Тайного Санту скасовано: у колі лишилося замало людей',
    en: 'Secret Santa is cancelled: too few people are left in the circle',
    page: 'me',
  },
};

function bodyOf(entry: Notification, language: Language): string {
  const text = texts[entry.kind]!;
  if (entry.kind !== 'retention_warning') {
    return text[language];
  }
  if (language === 'en') {
    return entry.count === 1
      ? "The group's data will be deleted tomorrow"
      : `The group's data will be deleted in ${entry.count} days`;
  }
  return entry.count === 1 ? 'Завтра дані групи буде видалено' : `Через ${entry.count} днів дані групи буде видалено`;
}

/** Decides whether a recorded entry also becomes a push, and sends it. Never throws. */
@Injectable()
export class PushNotifier implements NotificationDelivery {
  private readonly log = new Logger(PushNotifier.name);

  constructor(
    private readonly push: PushService,
    @Inject(GROUPS) private readonly groups: GroupRepository,
    @Inject(MEMBERS) private readonly members: MemberRepository,
    @Inject(NOTIFICATIONS) private readonly notifications: NotificationRepository,
    @Inject(CLOCK) private readonly clock: () => Date,
    @Optional() @Inject(PERSONAL_MESSENGER) private readonly messenger?: PersonalMessenger,
  ) {}

  async deliver(groupId: string, entry: Notification): Promise<void> {
    try {
      await this.send(groupId, entry);
    } catch (error) {
      this.log.warn(`push not sent: ${error instanceof Error ? error.name : 'unknown'}`);
    }
    try {
      await this.toPrivateChat(groupId, entry);
    } catch (error) {
      this.log.warn(`private message not sent: ${error instanceof Error ? error.name : 'unknown'}`);
    }
  }

  /** Personal news also goes to the member's private chat with the bot, when they linked one. */
  private async toPrivateChat(groupId: string, entry: Notification): Promise<void> {
    const text = texts[entry.kind];
    if (!this.messenger || !text || !privateChatKinds.includes(entry.kind) || entry.memberId.startsWith('org:')) {
      return;
    }
    const [group, member] = await Promise.all([
      this.groups.get(groupId),
      this.members.get(entry.groupId, entry.memberId),
    ]);
    const chat = member?.telegramDm;
    if (!group || !chat || member.status !== 'active' || inQuietHours(this.clock(), group.timezone)) {
      return;
    }
    const category = categoryOf(entry.kind);
    if (category !== 'service' && !prefsOf(member)[category]) {
      return;
    }
    const result = await this.messenger.send(
      chat.chatId,
      bodyOf(entry, languageOf(group)),
      `/g/${groupId}/${text.page}`,
    );
    if (result === 'gone') {
      await this.members.update(entry.groupId, member.id, { telegramDm: undefined });
    }
  }

  private async send(groupId: string, entry: Notification): Promise<void> {
    const text = texts[entry.kind];
    const group = await this.groups.get(groupId);
    const accounts = text && group ? await this.accountsFor(group.ownerUid, entry) : [];
    const now = this.clock();
    if (!text || !group || accounts.length === 0 || inQuietHours(now, group.timezone)) {
      return;
    }
    if (!personalKinds.includes(entry.kind) && (await this.pushedToday(entry, group.timezone, now)) >= dailyPushCap) {
      return;
    }
    const report = await this.push.sendToUsers(accounts, {
      notification: { title: 'CommandVibe', body: bodyOf(entry, languageOf(group)) },
      data: { route: `/g/${groupId}/${text.page}`, kind: entry.kind },
    });
    if (report.sent > 0) {
      await this.notifications.markPushed(entry.groupId, entry.id, now);
    }
  }

  /** Accounts whose devices should get the push; empty when the addressee opted out or left. */
  private async accountsFor(ownerUid: string, entry: Notification): Promise<string[]> {
    if (entry.memberId.startsWith('org:')) {
      return categoryOf(entry.kind) === 'service' ? [`o:${ownerUid}`] : [];
    }
    const member = await this.members.get(entry.groupId, entry.memberId);
    if (member?.status !== 'active') {
      return [];
    }
    const category = categoryOf(entry.kind);
    if (category !== 'service' && !prefsOf(member)[category]) {
      return [];
    }
    return accountIdsOfMember(member);
  }

  private async pushedToday(entry: Notification, timeZone: string, now: Date): Promise<number> {
    const start = localDayStart(now, timeZone).getTime();
    const recent = await this.notifications.list(entry.groupId, entry.memberId, maxNotificationsPerMember);
    return recent.filter((n) => n.pushedAt && n.pushedAt.getTime() >= start && !personalKinds.includes(n.kind)).length;
  }
}
