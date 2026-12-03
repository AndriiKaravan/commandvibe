import { BadGatewayException, Inject, Injectable, NotFoundException, Optional } from '@nestjs/common';
import { Group, languageOf } from '../data/models';
import { GROUPS, GroupRepository } from '../data/repositories';
import { GroupsService, PUBLIC_APP_URL } from '../groups/groups.service';
import { ChatNews } from '../notifications/chat-texts';
import { UrlSealer } from './sealing';
import { URL_SEALER } from './webhook-announcer';
import { WEBHOOK_SENDER, WebhookSender } from './webhook-sender';
import { WebhookKind, parseWebhookUrl, webhookHint } from './webhook-url';

export interface ChatWebhookView {
  kind?: WebhookKind;
  hint?: string;
}

/** The organizer's Slack or Teams webhook: set, tried, removed; the link itself never leaves the server. */
@Injectable()
export class ChatWebhooksService {
  constructor(
    private readonly groupsService: GroupsService,
    @Inject(GROUPS) private readonly groups: GroupRepository,
    @Inject(WEBHOOK_SENDER) private readonly sender: WebhookSender,
    @Inject(PUBLIC_APP_URL) private readonly appUrl: string,
    @Optional() @Inject(URL_SEALER) private readonly sealer?: UrlSealer | null,
  ) {}

  async view(ownerUid: string, groupId: string): Promise<ChatWebhookView> {
    const group = await this.owned(ownerUid, groupId);
    const hook = group.chatWebhook;
    return hook ? { kind: hook.kind, hint: hook.hint } : {};
  }

  async set(ownerUid: string, groupId: string, body: { kind?: unknown; url?: unknown }): Promise<ChatWebhookView> {
    const sealer = this.enabled();
    await this.owned(ownerUid, groupId);
    const { kind, url } = parseWebhookUrl(body?.url, body?.kind);
    const hint = webhookHint(url);
    await this.groups.update(groupId, {
      chatWebhook: { kind, sealed: sealer.seal(url), hint, failures: 0 },
      chatWebhookLostAt: undefined,
    });
    return { kind, hint };
  }

  /** Sends a hello now, so the organizer sees the link works; a failure here counts for nothing. */
  async test(ownerUid: string, groupId: string): Promise<void> {
    const sealer = this.enabled();
    const group = await this.owned(ownerUid, groupId);
    const hook = group.chatWebhook;
    if (!hook) {
      throw new NotFoundException('no_webhook');
    }
    const result = await this.sender.send(hook.kind, sealer.open(hook.sealed), this.hello(group), languageOf(group));
    if (result === 'failed') {
      throw new BadGatewayException('webhook_failed');
    }
  }

  async remove(ownerUid: string, groupId: string): Promise<void> {
    await this.owned(ownerUid, groupId);
    await this.groups.update(groupId, { chatWebhook: undefined, chatWebhookLostAt: undefined });
  }

  private hello(group: Group): ChatNews {
    return languageOf(group) === 'en'
      ? { text: `✅ CommandVibe is connected: news of «${group.name}» will come here.`, url: this.appUrl }
      : { text: `✅ CommandVibe підключено: сюди приходитимуть новини гри «${group.name}».`, url: this.appUrl };
  }

  private enabled(): UrlSealer {
    if (!this.sealer) {
      throw new NotFoundException();
    }
    return this.sealer;
  }

  private async owned(ownerUid: string, groupId: string): Promise<Group> {
    this.enabled();
    return this.groupsService.owned(ownerUid, groupId);
  }
}
