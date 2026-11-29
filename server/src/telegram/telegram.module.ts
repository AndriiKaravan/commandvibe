import { DynamicModule, Module } from '@nestjs/common';
import { GroupsModule } from '../groups/groups.module';
import { CHAT_ANNOUNCER, CHAT_QUEUE_RUNNER, PERSONAL_MESSENGER } from '../notifications/chat-announcer';
import { TelegramDmController } from './telegram-dm.controller';
import { TelegramDmService } from './telegram-dm.service';
import { TelegramAnnouncer } from './telegram-announcer';
import { FakeTelegramApi, HttpTelegramApi, PacedTelegramApi } from './telegram-api';
import { TelegramLinkService } from './telegram-link.service';
import { TelegramOwnerController } from './telegram-owner.controller';
import { TELEGRAM_API, TELEGRAM_BOT_USERNAME, TELEGRAM_WEBHOOK_SECRET } from './telegram-tokens';
import { TELEGRAM_BOT_TOKEN, TelegramVerifier } from './telegram-verifier';
import { TelegramWebhookController } from './telegram-webhook.controller';

/** The bot token and webhook secret come from the environment (Secret Manager in Cloud Run); never from code. */
@Module({})
export class TelegramModule {
  static forRoot(storage: 'memory' | 'firestore'): DynamicModule {
    const token = process.env.TELEGRAM_BOT_TOKEN || undefined;
    return {
      module: TelegramModule,
      global: true,
      imports: [GroupsModule],
      controllers: [TelegramWebhookController, TelegramOwnerController, TelegramDmController],
      providers: [
        { provide: TELEGRAM_BOT_TOKEN, useValue: token },
        { provide: TELEGRAM_WEBHOOK_SECRET, useValue: process.env.TELEGRAM_WEBHOOK_SECRET || undefined },
        { provide: TELEGRAM_BOT_USERNAME, useValue: process.env.TELEGRAM_BOT_USERNAME || undefined },
        {
          provide: TELEGRAM_API,
          useValue:
            token && storage === 'firestore' ? new PacedTelegramApi(new HttpTelegramApi(token)) : new FakeTelegramApi(),
        },
        TelegramVerifier,
        TelegramLinkService,
        TelegramAnnouncer,
        { provide: CHAT_ANNOUNCER, useExisting: TelegramAnnouncer },
        { provide: CHAT_QUEUE_RUNNER, useExisting: TelegramAnnouncer },
        TelegramDmService,
        { provide: PERSONAL_MESSENGER, useExisting: TelegramDmService },
      ],
      exports: [TelegramVerifier, TELEGRAM_API, CHAT_ANNOUNCER, CHAT_QUEUE_RUNNER, PERSONAL_MESSENGER],
    };
  }
}
