import { FakeTelegramApi, HttpTelegramApi, PacedTelegramApi } from './telegram-api';

describe('HttpTelegramApi', () => {
  const answer = (status: number, body: unknown) =>
    jest.spyOn(global, 'fetch').mockResolvedValue(new Response(JSON.stringify(body), { status }));

  afterEach(() => jest.restoreAllMocks());

  it('should report a delivered message', async () => {
    answer(200, { ok: true });
    await expect(new HttpTelegramApi('t').sendMessage('-1', 'hi')).resolves.toBe('sent');
  });

  it('should report the new id of a chat that became a supergroup', async () => {
    answer(400, { ok: false, parameters: { migrate_to_chat_id: -100123 } });
    await expect(new HttpTelegramApi('t').sendMessage('-1', 'hi')).resolves.toEqual({ migratedTo: '-100123' });
  });

  it('should report a chat the bot can no longer write to', async () => {
    answer(403, { ok: false, description: 'Forbidden: bot was kicked from the group chat' });
    await expect(new HttpTelegramApi('t').sendMessage('-1', 'hi')).resolves.toBe('gone');
    answer(400, { ok: false, description: 'Bad Request: chat not found' });
    await expect(new HttpTelegramApi('t').sendMessage('-1', 'hi')).resolves.toBe('gone');
  });

  it('should treat other failures as passing trouble', async () => {
    answer(429, { ok: false, parameters: { retry_after: 3 } });
    await expect(new HttpTelegramApi('t').sendMessage('-1', 'hi')).resolves.toBe('failed');
    jest.spyOn(global, 'fetch').mockRejectedValue(new Error('offline'));
    await expect(new HttpTelegramApi('t').sendMessage('-1', 'hi')).resolves.toBe('failed');
  });
});

describe('PacedTelegramApi', () => {
  beforeEach(() => jest.useFakeTimers());
  afterEach(() => jest.useRealTimers());

  it('should space the sends so the bot stays under its per-second limit', async () => {
    const inner = new FakeTelegramApi();
    const paced = new PacedTelegramApi(inner, 10);

    const all = Promise.all([0, 1, 2].map((index) => paced.sendMessage(`${index}`, 'hi')));
    await jest.advanceTimersByTimeAsync(0);
    expect(inner.sent.map((message) => message.chatId)).toEqual(['0']);
    await jest.advanceTimersByTimeAsync(99);
    expect(inner.sent).toHaveLength(1);
    await jest.advanceTimersByTimeAsync(1);
    expect(inner.sent).toHaveLength(2);
    await jest.advanceTimersByTimeAsync(100);

    expect(await all).toEqual(['sent', 'sent', 'sent']);
    expect(inner.sent.map((message) => message.chatId)).toEqual(['0', '1', '2']);
  });

  it('should send at once when the bot has been quiet', async () => {
    const inner = new FakeTelegramApi();
    const paced = new PacedTelegramApi(inner, 10);
    await paced.sendMessage('1', 'hi');
    await jest.advanceTimersByTimeAsync(500);

    const later = paced.sendMessage('2', 'hi');
    await jest.advanceTimersByTimeAsync(0);
    expect(inner.sent).toHaveLength(2);
    await later;
  });
});
