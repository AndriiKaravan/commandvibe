import {
  Body,
  Controller,
  Headers,
  HttpCode,
  Inject,
  NotFoundException,
  Post,
  UnauthorizedException,
} from '@nestjs/common';
import { Public } from '../common/public.decorator';
import { safeEqual } from '../common/tokens';
import { TelegramApi } from './telegram-api';
import { TelegramLinkService } from './telegram-link.service';
import { TELEGRAM_API, TELEGRAM_BOT_USERNAME, TELEGRAM_WEBHOOK_SECRET } from './telegram-tokens';

interface Update {
  message?: { text?: unknown; chat?: { id?: unknown; type?: unknown } };
}

/** `/connect CODE` or `/connect@BotName CODE`. */
const connectCommand = /^\/connect(?:@(\w+))?\s+(\S+)\s*$/;

/** Where Telegram delivers updates; callers prove themselves with the secret set at `setWebhook`. */
@Controller('telegram')
export class TelegramWebhookController {
  constructor(
    private readonly links: TelegramLinkService,
    @Inject(TELEGRAM_API) private readonly api: TelegramApi,
    @Inject(TELEGRAM_WEBHOOK_SECRET) private readonly secret: string | undefined,
    @Inject(TELEGRAM_BOT_USERNAME) private readonly botName: string | undefined,
  ) {}

  /** In a chat with several bots, `/connect@OtherBot` is that bot's business. */
  private forThisBot(mention: string | undefined): boolean {
    return !mention || !this.botName || mention.toLowerCase() === this.botName.toLowerCase();
  }

  @Public()
  @Post('webhook')
  @HttpCode(200)
  async webhook(
    @Body() update: Update,
    @Headers('x-telegram-bot-api-secret-token') given?: string,
  ): Promise<{ ok: true }> {
    if (!this.secret) {
      throw new NotFoundException();
    }
    if (typeof given !== 'string' || !safeEqual(given, this.secret)) {
      throw new UnauthorizedException();
    }
    const message = update?.message;
    const command = typeof message?.text === 'string' ? connectCommand.exec(message.text.trim()) : null;
    const chatId = message?.chat?.id;
    const type = message?.chat?.type;
    if (
      command &&
      this.forThisBot(command[1]) &&
      typeof chatId === 'number' &&
      (type === 'group' || type === 'supergroup')
    ) {
      const linked = await this.links.connect(command[2], String(chatId));
      await this.api.sendMessage(
        String(chatId),
        linked
          ? 'Готово! Тепер я пишу сюди, коли відкривається завдання дня й розкриваються фото.'
          : 'Код недійсний або прострочений. Створи новий у застосунку.',
      );
    }
    return { ok: true };
  }
}
