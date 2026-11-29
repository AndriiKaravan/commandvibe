import { INestApplication } from '@nestjs/common';
import { aSubmission } from '../src/data/repositories.contract';
import { CELLS, CellRepository, SUBMISSIONS, SubmissionRepository } from '../src/data/repositories';
import { gameFixture } from './game-fixture';
import { FakeFirebase, createTestApp } from './test-app';

const dayMs = 24 * 60 * 60 * 1000;

describe('Jokers', () => {
  let app: INestApplication;
  const firebase = new FakeFirebase();
  let fixture: ReturnType<typeof gameFixture>;

  beforeAll(async () => {
    app = await createTestApp({ firebase });
    fixture = gameFixture(app, firebase);
  });

  afterAll(async () => {
    await app.close();
  });

  const jokers = (groupId: string, auth: string) =>
    fixture.api().get(`/groups/${groupId}/me/jokers`).set('authorization', auth);
  const use = (groupId: string, auth: string, body: object) =>
    fixture.api().post(`/groups/${groupId}/me/jokers`).set('authorization', auth).send(body);
  const journal = async (groupId: string, auth: string) =>
    (await fixture.api().get(`/groups/${groupId}/points`).set('authorization', auth)).body.entries as {
      dayIndex: number;
      kind: string;
      amount: number;
    }[];

  /** Ira did days 0–5 on their day, so today (day 6) she holds two jokers; Taras did nothing. */
  async function sixDaysIn() {
    const game = await fixture.startedGame();
    const ira = await fixture.join(game.token, 'Ira');
    const taras = await fixture.join(game.token, 'Taras');
    const cells = app.get<CellRepository>(CELLS);
    const today = (await cells.get(game.groupId, 0))!.opensAt.getTime();
    const shifted = (await cells.list(game.groupId)).map((cell) => {
      const opensAt = new Date(cell.opensAt.getTime() - 6 * dayMs);
      return cell.dayIndex < 6
        ? { ...cell, opensAt, state: 'open' as const, openedAt: opensAt }
        : { ...cell, opensAt, state: 'closed' as const, openedAt: undefined };
    });
    await cells.replaceAll(game.groupId, shifted);
    const submissions = app.get<SubmissionRepository>(SUBMISSIONS);
    for (let day = 0; day < 6; day++) {
      const at = new Date(today - (6 - day) * dayMs + 60_000);
      await submissions.put({ ...aSubmission(game.groupId, day, ira.memberId), submittedAt: at, updatedAt: at }, null);
    }
    await fixture.api().get(`/groups/${game.groupId}/today`).set('authorization', ira.auth).expect(200);
    return { ...game, ira, taras };
  }

  it('should earn a joker for every three days in a row and show how far the next one is', async () => {
    const { groupId, ira, taras } = await sixDaysIn();
    expect((await jokers(groupId, ira.auth)).body).toEqual({
      available: 2,
      nextIn: 3,
      streakLength: 3,
      used: [],
      today: { dayIndex: 6, done: false },
    });
    expect((await jokers(groupId, taras.auth)).body).toMatchObject({ available: 0, nextIn: 3 });
  });

  it('should count a skipped day as done and allow one joker a day', async () => {
    const { groupId, ira } = await sixDaysIn();
    const skipped = await use(groupId, ira.auth, { kind: 'skip' });
    expect(skipped.status).toBe(201);
    expect(skipped.body).toMatchObject({
      available: 1,
      used: [{ dayIndex: 6, kind: 'skip' }],
      today: { used: 'skip' },
    });
    expect((await use(groupId, ira.auth, { kind: 'double' })).body.message).toBe('joker_used_today');
    expect(await journal(groupId, ira.auth)).toContainEqual({ dayIndex: 6, kind: 'skip', amount: 10 });
  });

  it('should pass a joker on, refuse a skip after a photo and double the base', async () => {
    const { groupId, ira, taras } = await sixDaysIn();
    expect((await use(groupId, ira.auth, { kind: 'gift', to: taras.memberId })).status).toBe(201);
    expect((await jokers(groupId, ira.auth)).body.available).toBe(1);
    expect((await jokers(groupId, taras.auth)).body.available).toBe(1);

    expect((await fixture.submit(groupId, taras, 6)).status).toBe(201);
    expect((await use(groupId, taras.auth, { kind: 'skip' })).body.message).toBe('already_done');
    expect((await use(groupId, taras.auth, { kind: 'double' })).status).toBe(201);
    expect(await journal(groupId, taras.auth)).toContainEqual({ dayIndex: 6, kind: 'double', amount: 10 });
    expect((await use(groupId, taras.auth, { kind: 'gift', to: ira.memberId })).body.message).toBe('no_joker');
  });

  it('should refuse a gift to yourself, to a stranger and a bad body', async () => {
    const { groupId, ira } = await sixDaysIn();
    expect((await use(groupId, ira.auth, { kind: 'gift', to: ira.memberId })).status).toBe(400);
    expect((await use(groupId, ira.auth, { kind: 'gift', to: 'abcdefabcdefabcdefab' })).status).toBe(404);
    expect((await use(groupId, ira.auth, { kind: 'triple' })).status).toBe(400);
    expect((await fixture.api().get(`/groups/${groupId}/me/jokers`)).status).toBe(401);
  });
});
