import { Inject, Injectable, Logger, Optional } from '@nestjs/common';
import { CLOCK } from '../auth/session.service';
import { Notification, NotificationKind } from '../data/models';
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
];

/** What goes to a private chat: news about the person, never group-wide traffic. */
const privateChatKinds: readonly NotificationKind[] = ['my_turn', 'reminder', 'nudge', 'santa_drawn', 'santa_hint'];

const texts: Partial<Record<NotificationKind, { body: string; page: 'today' | 'feed' | 'me' | 'complaints' }>> = {
  day_opened: { body: 'Відкрито нове завдання дня', page: 'today' },
  my_turn: { body: 'Твоя черга обирати завдання', page: 'today' },
  reminder: { body: 'Сьогодні ще чекає завдання', page: 'today' },
  comment: { body: 'Новий коментар до твого фото', page: 'feed' },
  pending_member: { body: 'Новий учасник чекає підтвердження', page: 'me' },
  complaint: { body: 'Є скарга на фото', page: 'complaints' },
  retention_warning: { body: 'Дані групи скоро буде видалено', page: 'me' },
  nudge: { body: 'Тебе штурхнули: завдання дня ще чекає', page: 'today' },
  santa_drawn: { body: 'Тайний Санта: дізнайся, кому даруєш', page: 'me' },
  santa_hint: { body: 'Твій Тайний Санта надіслав підказку', page: 'me' },
  santa_too_few: { body: 'Тайний Санта: замало учасників для жеребкування', page: 'me' },
};

function bodyOf(entry: Notification, fallback: string): string {
  if (entry.kind !== 'retention_warning') {
    return fallback;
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
    const result = await this.messenger.send(chat.chatId, bodyOf(entry, text.body), `/g/${groupId}/${text.page}`);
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
      notification: { title: 'CommandVibe', body: bodyOf(entry, text.body) },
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
