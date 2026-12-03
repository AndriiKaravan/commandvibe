import { DynamicModule, Module } from '@nestjs/common';
import { CLOCK } from '../auth/session.service';
import { GROUPS, GroupRepository } from '../data/repositories';
import { GroupsModule } from '../groups/groups.module';
import { PUBLIC_APP_URL } from '../groups/groups.service';
import { CHAT_ANNOUNCER, CHAT_QUEUE_RUNNER } from '../notifications/chat-announcer';
import { CHAT_DESTINATIONS, ChatFanout } from '../notifications/chat-fanout';
import { TELEGRAM_ANNOUNCER } from '../telegram/telegram-tokens';
import { TelegramAnnouncer } from '../telegram/telegram-announcer';
import { ChatWebhooksController } from './chat-webhooks.controller';
import { ChatWebhooksService } from './chat-webhooks.service';
import { UrlSealer, sealerFromEnv } from './sealing';
import { URL_SEALER, WebhookAnnouncer } from './webhook-announcer';
import { FakeWebhookSender, HttpWebhookSender, WEBHOOK_SENDER, WebhookSender } from './webhook-sender';

/**
 * Group news in Slack and Teams, and the one place that hands every chat the news.
 * Without WEBHOOK_URL_KEY on real storage the webhook part is off; Telegram goes on as before.
 */
@Module({})
export class ChatWebhooksModule {
  static forRoot(storage: 'memory' | 'firestore'): DynamicModule {
    return {
      module: ChatWebhooksModule,
      global: true,
      imports: [GroupsModule],
      controllers: [ChatWebhooksController],
      providers: [
        { provide: URL_SEALER, useValue: sealerFromEnv(storage) ?? null },
        {
          provide: WEBHOOK_SENDER,
          // Local and test runs never post to a real channel.
          useValue: storage === 'firestore' ? new HttpWebhookSender() : new FakeWebhookSender(),
        },
        ChatWebhooksService,
        {
          provide: CHAT_DESTINATIONS,
          inject: [GROUPS, WEBHOOK_SENDER, URL_SEALER, CLOCK, PUBLIC_APP_URL, TELEGRAM_ANNOUNCER],
          useFactory: (
            groups: GroupRepository,
            sender: WebhookSender,
            sealer: UrlSealer | null,
            clock: () => Date,
            appUrl: string,
            telegram: TelegramAnnouncer,
          ) => [telegram, sealer ? new WebhookAnnouncer(groups, sender, sealer, clock, appUrl) : null],
        },
        ChatFanout,
        { provide: CHAT_ANNOUNCER, useExisting: ChatFanout },
        { provide: CHAT_QUEUE_RUNNER, useExisting: ChatFanout },
      ],
      exports: [CHAT_ANNOUNCER, CHAT_QUEUE_RUNNER, WEBHOOK_SENDER],
    };
  }
}
