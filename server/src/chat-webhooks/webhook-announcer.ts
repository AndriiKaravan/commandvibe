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
        const group = await this.groups.get(due.id);
        const hook = group?.chatWebhook;
        if (!group || !hook?.queue) {
          continue;
        }
        if (inQuietHours(now, group.timezone)) {
          await this.save(group, { ...hook, queue: { ...hook.queue, sendAt: nextMorning(now, group.timezone) } });
          continue;
        }
        await this.deliver(group, hook, hook.queue.items, now);
      } catch (error) {
        this.log.warn(`webhook news failed: ${error instanceof Error ? error.name : 'unknown'}`);
      }
    }
  }

  private async say(groupId: string, news: (language: Language) => ChatNews): Promise<void> {
    try {
      const group = await this.groups.get(groupId);
      const hook = group?.chatWebhook;
      if (!group || !hook) {
        return;
      }
      const now = this.clock();
      const item = news(languageOf(group));
      if (hook.queue) {
        // Others still wait: this one goes after them, so the channel reads in order.
        await this.save(group, { ...hook, queue: { ...hook.queue, items: waiting([...hook.queue.items, item]) } });
        return;
      }
      if (inQuietHours(now, group.timezone)) {
        await this.save(group, { ...hook, queue: { sendAt: nextMorning(now, group.timezone), items: [item] } });
        return;
      }
      await this.deliver(group, hook, [item], now);
    } catch (error) {
      this.log.warn(`webhook news failed: ${error instanceof Error ? error.name : 'unknown'}`);
    }
  }

  /** Sends [items] in order; the first failure keeps it and the rest for a retry, or turns the hook off. */
  private async deliver(group: Group, hook: ChatWebhook, items: ChatNews[], now: Date): Promise<void> {
    let url: string;
    try {
      url = this.sealer.open(hook.sealed);
    } catch {
      this.log.warn(`webhook link of group ${groupTag(group.id)} could not be opened`);
      return this.failed(group, hook, items, now);
    }
    const language = languageOf(group);
    for (const [index, item] of items.entries()) {
      if ((await this.sender.send(hook.kind, url, item, language)) === 'failed') {
        return this.failed(group, hook, items.slice(index), now);
      }
    }
    await this.save(group, { kind: hook.kind, sealed: hook.sealed, hint: hook.hint, failures: 0 });
  }

  private async failed(group: Group, hook: ChatWebhook, left: ChatNews[], now: Date): Promise<void> {
    const failures = hook.failures + 1;
    if (failures >= maxFailures) {
      this.log.warn(`webhook of group ${groupTag(group.id)} turned off after ${failures} failures`);
      await this.groups.update(group.id, { chatWebhook: undefined, chatWebhookLostAt: now });
      return;
    }
    const sendAt = new Date(now.getTime() + retryDelaysMs[failures - 1]);
    await this.save(group, { ...hook, failures, queue: { sendAt, items: waiting(left) } });
  }

  private async save(group: Group, hook: ChatWebhook): Promise<void> {
    await this.groups.update(group.id, { chatWebhook: hook });
  }
}

const waiting = (items: ChatNews[]): ChatNews[] => items.slice(-maxWaiting);
