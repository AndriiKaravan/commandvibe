import { Inject, Injectable, Optional } from '@nestjs/common';
import { CLOCK } from '../auth/session.service';
import { TelegramUser, verifyInitData } from './init-data';

export const TELEGRAM_BOT_TOKEN = Symbol('TELEGRAM_BOT_TOKEN');

/** Checks Mini App data against this deployment's bot; inactive (everything refused) without a token. */
@Injectable()
export class TelegramVerifier {
  constructor(
    @Optional() @Inject(TELEGRAM_BOT_TOKEN) private readonly botToken: string | undefined,
    @Inject(CLOCK) private readonly clock: () => Date,
  ) {}

  get enabled(): boolean {
    return Boolean(this.botToken);
  }

  verify(initData: unknown): TelegramUser | undefined {
    return typeof initData === 'string' && this.botToken
      ? verifyInitData(initData, this.botToken, this.clock())
      : undefined;
  }
}
