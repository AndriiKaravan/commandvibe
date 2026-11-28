import { Module } from '@nestjs/common';
import { TELEGRAM_BOT_TOKEN, TelegramVerifier } from './telegram-verifier';

/** The bot token comes from the environment (Secret Manager in Cloud Run); never from code. */
@Module({
  providers: [
    { provide: TELEGRAM_BOT_TOKEN, useFactory: () => process.env.TELEGRAM_BOT_TOKEN || undefined },
    TelegramVerifier,
  ],
  exports: [TelegramVerifier, TELEGRAM_BOT_TOKEN],
})
export class TelegramModule {}
