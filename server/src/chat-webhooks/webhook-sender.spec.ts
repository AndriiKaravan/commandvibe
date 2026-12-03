import { HttpWebhookSender, cardOf } from './webhook-sender';

const news = { text: '🎯 День 1: відкрито нове завдання!', call: 'Заходь', url: 'https://app.test' };
const slackUrl = 'https://hooks.slack.com/services/T/B/x';
const teamsUrl = 'https://acme.webhook.office.com/webhookb2/x';

type Call = { url: string; init: RequestInit };

function sender(reply: (call: Call) => Promise<Response>) {
  const calls: Call[] = [];
  const fetchFn = async (url: string | URL | Request, init?: RequestInit) => {
    const call = { url: String(url), init: init ?? {} };
    calls.push(call);
    return reply(call);
  };
  return { calls, sender: new HttpWebhookSender(fetchFn as typeof fetch) };
}

describe('cardOf', () => {
  it('should give Slack its text and a button to open the app', () => {
    expect(cardOf('slack', news, 'uk')).toEqual({
      text: news.text,
      blocks: [
        { type: 'section', text: { type: 'mrkdwn', text: news.text } },
        {
          type: 'actions',
          elements: [
            { type: 'button', text: { type: 'plain_text', text: 'Відкрити CommandVibe' }, url: 'https://app.test' },
          ],
        },
      ],
    });
  });

  it('should give Teams an Adaptive Card with the same', () => {
    expect(cardOf('teams', news, 'en')).toEqual({
      type: 'message',
      attachments: [
        {
          contentType: 'application/vnd.microsoft.card.adaptive',
          content: {
            $schema: 'http://adaptivecards.io/schemas/adaptive-card.json',
            type: 'AdaptiveCard',
            version: '1.4',
            body: [{ type: 'TextBlock', text: news.text, wrap: true }],
            actions: [{ type: 'Action.OpenUrl', title: 'Open CommandVibe', url: 'https://app.test' }],
          },
        },
      ],
    });
  });

  it('should keep Slack from reading the words as markup', () => {
    const card = cardOf('slack', { text: 'A <b> & <!channel>', url: 'https://app.test' }, 'en') as {
      blocks: { text?: { text: string } }[];
    };
    expect(card.blocks[0].text?.text).toBe('A &lt;b&gt; &amp; &lt;!channel&gt;');
  });
});

describe('HttpWebhookSender', () => {
  it('should post JSON, refuse to follow redirects and stop waiting after 5 seconds', async () => {
    const { calls, sender: s } = sender(async () => new Response('ok', { status: 200 }));
    expect(await s.send('slack', slackUrl, news, 'uk')).toBe('sent');
    expect(calls[0].init.method).toBe('POST');
    expect(calls[0].init.redirect).toBe('manual');
    expect((calls[0].init.headers as Record<string, string>)['content-type']).toBe('application/json');
    expect(calls[0].init.signal).toBeInstanceOf(AbortSignal);
  });

  it("should read Slack's answers: only ok is sent", async () => {
    const answer = (body: string, status: number) => sender(async () => new Response(body, { status })).sender;
    expect(await answer('invalid_token', 200).send('slack', slackUrl, news, 'uk')).toBe('failed');
    expect(await answer('no_service', 404).send('slack', slackUrl, news, 'uk')).toBe('failed');
  });

  it("should read Teams' answers: 200 and 202 are sent", async () => {
    for (const status of [200, 202]) {
      const { sender: s } = sender(async () => new Response(status === 202 ? null : '1', { status }));
      expect(await s.send('teams', teamsUrl, news, 'uk')).toBe('sent');
    }
    const { sender: bad } = sender(async () => new Response('', { status: 400 }));
    expect(await bad.send('teams', teamsUrl, news, 'uk')).toBe('failed');
  });

  it('should count a redirect, a timeout or a broken network as a failure', async () => {
    const redirect = sender(async () => new Response(null, { status: 302, headers: { location: 'http://10.0.0.1' } }));
    expect(await redirect.sender.send('slack', slackUrl, news, 'uk')).toBe('failed');
    expect(redirect.calls).toHaveLength(1);
    const timeout = sender(async () => {
      throw new DOMException('timed out', 'TimeoutError');
    });
    expect(await timeout.sender.send('slack', slackUrl, news, 'uk')).toBe('failed');
    const down = sender(async () => {
      throw new TypeError('fetch failed');
    });
    expect(await down.sender.send('teams', teamsUrl, news, 'uk')).toBe('failed');
  });
});
