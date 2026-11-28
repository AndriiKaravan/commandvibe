import { Logger } from '@nestjs/common';

/** The one thing the game asks of Telegram: say something in a chat. Never throws. */
export interface TelegramApi {
  sendMessage(chatId: string, text: string): Promise<void>;
}

/** Real Bot API over HTTPS. The token is part of the URL and must never reach a log. */
export class HttpTelegramApi implements TelegramApi {
  private readonly log = new Logger('Telegram');

  constructor(private readonly botToken: string) {}

  async sendMessage(chatId: string, text: string): Promise<void> {
    try {
      const response = await fetch(`https://api.telegram.org/bot${this.botToken}/sendMessage`, {
        method: 'POST',
        headers: { 'content-type': 'application/json' },
        body: JSON.stringify({ chat_id: chatId, text, disable_web_page_preview: true }),
        signal: AbortSignal.timeout(10_000),
      });
      if (!response.ok) {
        this.log.warn(`sendMessage failed with status ${response.status}`);
      }
    } catch (error) {
      this.log.warn(`sendMessage failed: ${error instanceof Error ? error.name : 'unknown'}`);
    }
  }
}

/** Records what would be sent; for tests and local runs without a bot. */
export class FakeTelegramApi implements TelegramApi {
  readonly sent: { chatId: string; text: string }[] = [];

  async sendMessage(chatId: string, text: string): Promise<void> {
    this.sent.push({ chatId, text });
  }
}
