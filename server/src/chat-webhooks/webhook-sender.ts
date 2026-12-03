import { Language } from '../data/models';
import { ChatNews } from '../notifications/chat-texts';
import { WebhookKind } from './webhook-url';

/** Posts one piece of news to an incoming webhook; never throws. */
export interface WebhookSender {
  send(kind: WebhookKind, url: string, news: ChatNews, language: Language): Promise<'sent' | 'failed'>;
}

export const WEBHOOK_SENDER = Symbol('WebhookSender');

const timeoutMs = 5000;

const openLabel = (language: Language) => (language === 'en' ? 'Open CommandVibe' : 'Відкрити CommandVibe');

// Slack reads <, > and & as markup: a name could otherwise ping the whole channel.
const slackEscape = (text: string) => text.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');

/** The message as each service wants it: Block Kit for Slack, an Adaptive Card for Teams. */
export function cardOf(kind: WebhookKind, news: ChatNews, language: Language): object {
  const label = openLabel(language);
  if (kind === 'slack') {
    const text = slackEscape(news.text);
    return {
      text,
      blocks: [
        { type: 'section', text: { type: 'mrkdwn', text } },
        { type: 'actions', elements: [{ type: 'button', text: { type: 'plain_text', text: label }, url: news.url }] },
      ],
    };
  }
  return {
    type: 'message',
    attachments: [
      {
        contentType: 'application/vnd.microsoft.card.adaptive',
        content: {
          $schema: 'http://adaptivecards.io/schemas/adaptive-card.json',
          type: 'AdaptiveCard',
          version: '1.4',
          body: [{ type: 'TextBlock', text: news.text, wrap: true }],
          actions: [{ type: 'Action.OpenUrl', title: label, url: news.url }],
        },
      },
    ],
  };
}

export class HttpWebhookSender implements WebhookSender {
  constructor(private readonly fetchFn: typeof fetch = fetch) {}

  async send(kind: WebhookKind, url: string, news: ChatNews, language: Language): Promise<'sent' | 'failed'> {
    try {
      const response = await this.fetchFn(url, {
        method: 'POST',
        headers: { 'content-type': 'application/json' },
        body: JSON.stringify(cardOf(kind, news, language)),
        // A redirect could lead the server anywhere; the link was checked, its target was not.
        redirect: 'manual',
        signal: AbortSignal.timeout(timeoutMs),
      });
      if (kind === 'slack') {
        return response.status === 200 && (await response.text()).trim() === 'ok' ? 'sent' : 'failed';
      }
      return response.status === 200 || response.status === 202 ? 'sent' : 'failed';
    } catch {
      return 'failed';
    }
  }
}

/** For tests and local runs: remembers what it was asked to send, and fails when told to. */
export class FakeWebhookSender implements WebhookSender {
  readonly sent: { kind: WebhookKind; url: string; news: ChatNews; language: Language }[] = [];
  failing = false;
  /** While set, every send waits for it: a slow channel. */
  gate?: Promise<void>;

  async send(kind: WebhookKind, url: string, news: ChatNews, language: Language): Promise<'sent' | 'failed'> {
    await this.gate;
    if (this.failing) {
      return 'failed';
    }
    this.sent.push({ kind, url, news, language });
    return 'sent';
  }
}
