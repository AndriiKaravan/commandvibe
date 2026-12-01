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
import { Logger } from '@nestjs/common';
import { Public } from '../common/public.decorator';
import { safeEqual } from '../common/tokens';
import { TelegramApi } from './telegram-api';
import { TelegramDmService } from './telegram-dm.service';
import { TelegramLinkService } from './telegram-link.service';
import { TELEGRAM_API, TELEGRAM_BOT_USERNAME, TELEGRAM_WEBHOOK_SECRET } from './telegram-tokens';

interface Update {
  message?: { text?: unknown; chat?: { id?: unknown; type?: unknown } };
}

/** `/connect CODE` or `/connect@BotName CODE`. */
const connectCommand = /^\/connect(?:@(\w+))?(?:\s+(\S+))?\s*$/i;

/** Where Telegram delivers updates; callers prove themselves with the secret set at `setWebhook`. */
/** `/start <param>` from a member pressing Start under their personal link. */
const startCommand = /^\/start\s+(\S+)$/;

/** A plain `/start` (or `/help`) in a private chat: someone who found the bot and wants to know what it is. */
const helloCommand = /^\/(?:start|help)(?:@(\w+))?$/i;

/** The Mini App's short name under the bot (`t.me/<bot>/<name>`); `TELEGRAM_MINI_APP` overrides the registered `play`. */
const miniAppName = process.env.TELEGRAM_MINI_APP || 'play';

/** How many `/connect` commands one chat gets answered per minute; a flood past that is left unanswered. */
const connectAnswersPerMinute = 8;

@Controller('telegram')
export class TelegramWebhookController {
  private readonly log = new Logger('TelegramWebhook');
  private readonly connectCalls = new Map<string, { since: number; count: number }>();

  constructor(
    private readonly links: TelegramLinkService,
    private readonly dm: TelegramDmService,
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
    const start = typeof message?.text === 'string' ? startCommand.exec(message.text.trim()) : null;
    if (start && message?.chat?.type === 'private' && typeof message.chat.id === 'number') {
      const linked = await this.dm.connect(start[1], String(message.chat.id));
      await this.api.sendMessage(
        String(message.chat.id),
        linked
          ? 'Готово! Особисті нагадування гри надходитимуть сюди. Вимкнути можна в застосунку, у вкладці «Я».\n' +
              'Done! Personal reminders of the game will come here. Turn them off in the app, under Me.'
          : 'Посилання недійсне або прострочене. Отримай нове в застосунку, у вкладці «Я».\n' +
              'This link is invalid or expired. Get a new one in the app, under Me.',
      );
      return { ok: true };
    }
    const hello = typeof message?.text === 'string' ? helloCommand.exec(message.text.trim()) : null;
    if (
      hello &&
      this.forThisBot(hello[1]) &&
      message?.chat?.type === 'private' &&
      typeof message.chat.id === 'number'
    ) {
      await this.api.sendMessage(
        String(message.chat.id),
        'Привіт! Це CommandVibe: щоденний фото-челендж для своїх. Відкрий гру кнопкою нижче. ' +
          'Щоб бот писав у чат команди, додай його в групу й надішли там /connect КОД (код — у застосунку, «Запросити → Telegram»).\n\n' +
          'Welcome to CommandVibe: a daily photo challenge for your team. Open the game with the button below. ' +
          'To have the bot post in your team chat, add it to the group and send /connect CODE there (the code is in the app, Invite → Telegram).',
        // Without the bot's name there is no link to the Mini App to offer (another environment, no bot set up).
        this.botName
          ? { button: { text: 'Відкрити гру · Open the game', url: `https://t.me/${this.botName}/${miniAppName}` } }
          : {},
      );
      return { ok: true };
    }
    const command = typeof message?.text === 'string' ? connectCommand.exec(message.text.trim()) : null;
    const chatId = message?.chat?.id;
    const type = message?.chat?.type;
    if (command && this.forThisBot(command[1]) && typeof chatId === 'number') {
      if (type === 'private') {
        await this.api.sendMessage(String(chatId), this.connectInPrivateHint());
      } else if ((type === 'group' || type === 'supergroup') && this.allowConnect(String(chatId))) {
        await this.answerConnect(command[2], String(chatId));
      }
    }
    return { ok: true };
  }

  /** A group chat may make the bot answer `/connect` only so often: every try costs a database read. */
  private allowConnect(chatId: string): boolean {
    const now = Date.now();
    if (this.connectCalls.size > 1000) {
      for (const [id, call] of this.connectCalls) {
        if (now - call.since > 60_000) this.connectCalls.delete(id);
      }
    }
    const call = this.connectCalls.get(chatId);
    if (!call || now - call.since > 60_000) {
      this.connectCalls.set(chatId, { since: now, count: 1 });
      return true;
    }
    call.count += 1;
    return call.count <= connectAnswersPerMinute;
  }

  /** A failure of the database must not turn into a 500: Telegram would deliver the same update again and again. */
  private async answerConnect(code: string | undefined, chatId: string): Promise<void> {
    try {
      await this.api.sendMessage(chatId, await this.connectGroup(code, chatId));
    } catch (error) {
      this.log.warn(`connect failed: ${error instanceof Error ? error.name : 'unknown'}`);
    }
  }

  /** Someone pasted the group's code into their own chat with the bot, where it cannot work. */
  private connectInPrivateHint(): string {
    const bot = this.botName ? `@${this.botName}` : 'бота / the bot';
    return (
      `Цю команду надсилайте в чаті вашої групи: додайте ${bot} у групу Telegram і надішліть там /connect КОД ` +
      '(код — у застосунку, «Запросити → Telegram»).\n' +
      `Send this command in your group chat: add ${bot} to your Telegram group and send /connect CODE there ` +
      '(the code is in the app, Invite → Telegram).'
    );
  }

  private async connectGroup(code: string | undefined, chatId: string): Promise<string> {
    if (!code) {
      return (
        'Надішліть /connect КОД, де КОД — із застосунку, «Запросити → Telegram».\n' +
        'Send /connect CODE, where CODE is from the app, Invite → Telegram.'
      );
    }
    const linked = await this.links.connect(code, chatId);
    return linked
      ? 'Готово! Тепер я пишу сюди, коли відкривається завдання дня й розкриваються фото.\n' +
          "Done! I'll post here when the day's task opens and the photos are revealed."
      : 'Код не дійсний, візьміть новий у «Запросити → Telegram».\n' +
          'The code is not valid; get a new one under Invite → Telegram.';
  }
}
