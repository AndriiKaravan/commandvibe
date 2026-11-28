import { HttpTelegramApi } from './telegram-api';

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
