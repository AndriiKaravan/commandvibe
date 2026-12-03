import { Inject, Injectable, Logger } from '@nestjs/common';
import { CLOCK } from '../auth/session.service';
import { groupTag } from '../common/observability';
import { ChatWebhook, Group, Language, languageOf } from '../data/models';
import { GROUPS, GroupRepository } from '../data/repositories';
import { PUBLIC_APP_URL } from '../groups/groups.service';
import { ChatAnnouncer, ChatQueueRunner } from '../notifications/chat-announcer';
import { ChatNews, chatTexts } from '../notifications/chat-texts';
import { inQuietHours, nextMorning } from '../notifications/quiet-hours';
import { UrlSealer } from './sealing';
import { WEBHOOK_SENDER, WebhookSender } from './webhook-sender';

export const URL_SEALER = Symbol('UrlSealer');

/** The third failure in a row turns the webhook off. */
const maxFailures = 3;
/** Waits before the next try, after the first and the second failure. */
const retryDelaysMs = [60_000, 5 * 60_000];
/** A night or a broken channel holds only a few pieces of news; older ones give way. */
const maxWaiting = 10;

/**
 * Writes the group-wide news to the team's Slack or Teams channel; never throws into the game.
 * The link is a secret: it is opened only to send, and never logged.
 */
@Injectable()
export class WebhookAnnouncer implements ChatAnnouncer, ChatQueueRunner {
  private readonly log = new Logger(WebhookAnnouncer.name);

  constructor(
    @Inject(GROUPS) private readonly groups: GroupRepository,
    @Inject(WEBHOOK_SENDER) private readonly sender: WebhookSender,
    @Inject(URL_SEALER) private readonly sealer: UrlSealer,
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

  /** Sends what waited for the morning or for a retry; called from the Scheduler tick. */
  async flush(now: Date): Promise<void> {
    for (const due of await this.groups.listWebhookDue(now)) {
      try {
        let claimed: { hook: ChatWebhook; items: ChatNews[] } | undefined;
        await this.groups.changeChatWebhook(due.id, (current) => {
          claimed = undefined;
          if (!current?.queue || current.queue.sendAt.getTime() > now.getTime()) {
            return undefined;
          }
          if (inQuietHours(now, due.timezone)) {
            return { hook: { ...current, queue: { ...current.queue, sendAt: nextMorning(now, due.timezone) } } };
          }
          claimed = { hook: current, items: current.queue.items };
          // Held for this tick: an overlapping tick finds it not yet due and leaves it.
          return { hook: { ...current, queue: { ...current.queue, sendAt: new Date(now.getTime() + claimMs) } } };
        });
        if (claimed) {
          await this.deliver(due, claimed.hook, claimed.items, claimed.items.length, now);
        }
      } catch (error) {
        this.log.warn(`webhook news failed: ${error instanceof Error ? error.name : 'unknown'}`);
      }
    }
  }

  private async say(groupId: string, news: (language: Language) => ChatNews): Promise<void> {
    try {
      const group = await this.groups.get(groupId);
      if (!group?.chatWebhook) {
        return;
      }
      const now = this.clock();
      const item = news(languageOf(group));
      let direct: ChatWebhook | undefined;
      await this.groups.changeChatWebhook(groupId, (current) => {
        direct = undefined;
        if (!current) {
          return undefined;
        }
        if (current.queue) {
          // Others still wait: this one goes after them, so the channel reads in order.
          return { hook: { ...current, queue: { ...current.queue, items: waiting([...current.queue.items, item]) } } };
        }
        if (inQuietHours(now, group.timezone)) {
          return { hook: { ...current, queue: { sendAt: nextMorning(now, group.timezone), items: [item] } } };
        }
        direct = current;
        return undefined;
      });
      if (direct) {
        await this.deliver(group, direct, [item], 0, now);
      }
    } catch (error) {
      this.log.warn(`webhook news failed: ${error instanceof Error ? error.name : 'unknown'}`);
    }
  }

  /**
   * Sends [items] in order to [hook]; the first [fromQueue] of them were taken from its queue. What is
   * written afterwards applies only while the stored link is still this one.
   */
  private async deliver(
    group: Group,
    hook: ChatWebhook,
    items: ChatNews[],
    fromQueue: number,
    now: Date,
  ): Promise<void> {
    let url: string | undefined;
    try {
      url = this.sealer.open(hook.sealed);
    } catch {
      this.log.warn(`webhook link of group ${groupTag(group.id)} could not be opened`);
    }
    const language = languageOf(group);
    let sent = 0;
    while (
      url !== undefined &&
      sent < items.length &&
      (await this.sender.send(hook.kind, url, items[sent], language)) === 'sent'
    ) {
      sent++;
    }
    if (sent === items.length) {
      if (fromQueue > 0 || hook.failures > 0) {
        await this.settle(group.id, hook, (current) => {
          const rest = (current.queue?.items ?? []).slice(fromQueue);
          return {
            kind: current.kind,
            sealed: current.sealed,
            hint: current.hint,
            failures: 0,
            ...(rest.length ? { queue: { sendAt: now, items: rest } } : {}),
          };
        });
      }
      return;
    }
    let off = false;
    await this.settle(group.id, hook, (current) => {
      const failures = current.failures + 1;
      off = failures >= maxFailures;
      if (off) {
        return { hook: undefined, lostAt: now };
      }
      const left = [...items.slice(sent), ...(current.queue?.items ?? []).slice(fromQueue)];
      const sendAt = new Date(now.getTime() + retryDelaysMs[failures - 1]);
      return { ...current, failures, queue: { sendAt, items: waiting(left) } };
    });
    if (off) {
      this.log.warn(`webhook of group ${groupTag(group.id)} turned off after ${maxFailures} failures`);
    }
  }

  /** Writes [next] only while the group still has the very link that was sent to. */
  private settle(
    groupId: string,
    hook: ChatWebhook,
    next: (current: ChatWebhook) => ChatWebhook | { hook: undefined; lostAt: Date },
  ): Promise<boolean> {
    return this.groups.changeChatWebhook(groupId, (current) => {
      if (!current || current.sealed !== hook.sealed) {
        return undefined;
      }
      const result = next(current);
      return 'sealed' in result ? { hook: result } : result;
    });
  }
}

/** How long a tick holds the news it is sending before another tick may take it. */
const claimMs = 2 * 60_000;

const waiting = (items: ChatNews[]): ChatNews[] => items.slice(-maxWaiting);
