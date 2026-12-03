import { BadRequestException } from '@nestjs/common';

export type WebhookKind = 'slack' | 'teams';

const maxUrlLength = 2048;

// The server sends to these hosts only: a webhook link must never point it at anything else.
const hosts: Record<WebhookKind, (host: string) => boolean> = {
  slack: (host) => host === 'hooks.slack.com',
  teams: (host) =>
    /^[a-z0-9-]+(\.[a-z0-9-]+)*\.(webhook\.office\.com|logic\.azure\.com|environment\.api\.powerplatform\.com)$/.test(
      host,
    ),
};

const kinds = Object.keys(hosts) as WebhookKind[];

/** An incoming-webhook link of [kind], checked to be one of the services' own HTTPS hosts. */
export function parseWebhookUrl(raw: unknown, kind: unknown): { kind: WebhookKind; url: string } {
  if (typeof kind !== 'string' || !kinds.includes(kind as WebhookKind)) {
    throw new BadRequestException('wrong_kind');
  }
  if (typeof raw !== 'string') {
    throw new BadRequestException('invalid_webhook_url');
  }
  const text = raw.trim();
  let url: URL;
  try {
    url = new URL(text);
  } catch {
    throw new BadRequestException('invalid_webhook_url');
  }
  const owner = kinds.find((each) => hosts[each](url.hostname));
  if (
    text.length > maxUrlLength ||
    url.protocol !== 'https:' ||
    url.username !== '' ||
    url.password !== '' ||
    url.port !== '' ||
    owner === undefined
  ) {
    throw new BadRequestException('invalid_webhook_url');
  }
  if (owner !== kind) {
    throw new BadRequestException('wrong_kind');
  }
  return { kind: owner, url: text };
}

/** What the organizer sees of a stored link: enough to recognise it, too little to use it. */
export function webhookHint(url: string): string {
  const parsed = new URL(url);
  return `${parsed.hostname}…/${parsed.pathname.slice(-4)}`;
}
