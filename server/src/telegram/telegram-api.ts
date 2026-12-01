import { logEvent } from '../common/observability';
import { Logger } from '@nestjs/common';

/**
 * What became of one message: delivered, a passing failure, a chat the bot lost for good,
 * or a group that Telegram turned into a supergroup with a new id.
 */
export type ChatSendResult = 'sent' | 'failed' | 'gone' | { migratedTo: string };

/** The one thing the game asks of Telegram: say something in a chat. Never throws. */
export interface TelegramApi {
  sendMessage(chatId: string, text: string, options?: SendOptions): Promise<ChatSendResult>;
}

/** One link button under the message (a Mini App or any page). */
export interface SendOptions {
  button?: { text: string; url: string };
}

type BotApiError = { description?: string; parameters?: { migrate_to_chat_id?: number } };

/** Real Bot API over HTTPS. The token is part of the URL and must never reach a log. */
export class HttpTelegramApi implements TelegramApi {
  private readonly log = new Logger('Telegram');

  constructor(private readonly botToken: string) {}

  async sendMessage(chatId: string, text: string, options: SendOptions = {}): Promise<ChatSendResult> {
    try {
      const response = await fetch(`https://api.telegram.org/bot${this.botToken}/sendMessage`, {
        method: 'POST',
        headers: { 'content-type': 'application/json' },
        body: JSON.stringify({
          chat_id: chatId,
          text,
          disable_web_page_preview: true,
          ...(options.button && {
            reply_markup: { inline_keyboard: [[{ text: options.button.text, url: options.button.url }]] },
          }),
        }),
        signal: AbortSignal.timeout(3_000),
      });
      if (response.ok) {
        return 'sent';
      }
      const result = sendFailure(response.status, (await response.json().catch(() => ({}))) as BotApiError);
      this.log.warn(`sendMessage failed with status ${response.status}`);
      logEvent('WARNING', 'telegram_send_failed', { status: response.status });
      return result;
    } catch (error) {
      this.log.warn(`sendMessage failed: ${error instanceof Error ? error.name : 'unknown'}`);
      logEvent('WARNING', 'telegram_send_failed', { status: 0 });
      return 'failed';
    }
  }
}

function sendFailure(status: number, body: BotApiError): ChatSendResult {
  const migrated = body.parameters?.migrate_to_chat_id;
  if (migrated !== undefined) {
    return { migratedTo: String(migrated) };
  }
  if (status === 403 || (status === 400 && /chat not found/i.test(body.description ?? ''))) {
    return 'gone';
  }
  return 'failed';
}

/** Telegram drops a bot's messages past about 30 a second, so every send waits for its slot. */
export class PacedTelegramApi implements TelegramApi {
  private nextSlot = 0;

  constructor(
    private readonly inner: TelegramApi,
    private readonly perSecond = 25,
  ) {}

  async sendMessage(chatId: string, text: string, options?: SendOptions): Promise<ChatSendResult> {
    const now = Date.now();
    const slot = Math.max(now, this.nextSlot);
    this.nextSlot = slot + 1000 / this.perSecond;
    if (slot > now) {
      await new Promise((resolve) => setTimeout(resolve, slot - now));
    }
    return this.inner.sendMessage(chatId, text, options);
  }
}

/** Records what would be sent; for tests and local runs without a bot. */
export class FakeTelegramApi implements TelegramApi {
  readonly sent: { chatId: string; text: string; button?: { text: string; url: string } }[] = [];

  /** What each message gets; every message is delivered unless a test says otherwise. */
  answer: (chatId: string) => ChatSendResult = () => 'sent';

  async sendMessage(chatId: string, text: string, options: SendOptions = {}): Promise<ChatSendResult> {
    this.sent.push({ chatId, text, ...(options.button && { button: options.button }) });
    return this.answer(chatId);
  }
}
