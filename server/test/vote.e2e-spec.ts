import { INestApplication } from '@nestjs/common';
import { gameFixture } from './game-fixture';
import { FakeFirebase, createTestApp } from './test-app';

describe('Vote mode', () => {
  let app: INestApplication;
  const firebase = new FakeFirebase();
  let fixture: ReturnType<typeof gameFixture>;

  // Voting ends at 10:00 group time, so a real clock fails these tests every day after ten in Kyiv.
  const kyivToday = new Intl.DateTimeFormat('en-CA', { timeZone: 'Europe/Kyiv' }).format(new Date());
  const clock = { now: new Date(`${kyivToday}T06:00:00Z`) };

  beforeAll(async () => {
    app = await createTestApp({ firebase, clock });
    fixture = gameFixture(app, firebase);
  });

  afterAll(async () => {
    await app.close();
  });

  async function votingGame() {
    const game = await fixture.startedGame({ mode: 'vote' });
    const ira = await fixture.join(game.token, 'Ira');
    const taras = await fixture.join(game.token, 'Taras');
    return { ...game, ira, taras };
  }

  const today = async (groupId: string, auth: string) =>
    (await fixture.api().get(`/groups/${groupId}/today`).set('authorization', auth)).body;
  const vote = (groupId: string, auth: string, body: unknown) =>
    fixture
      .api()
      .post(`/groups/${groupId}/vote`)
      .set('authorization', auth)
      .send(body as object);

  it('should let players vote for a card and the organizer close the vote', async () => {
    const { groupId, owner, ira, taras } = await votingGame();
    const before = await today(groupId, ira.auth);
    expect(before.day.state).toBe('voting');
    expect(before.day.task).toBeUndefined();
    expect(before.day.vote.options).toHaveLength(3);

    expect((await vote(groupId, ira.auth, { option: 1 })).status).toBe(204);
    expect((await vote(groupId, taras.auth, { option: 1 })).status).toBe(204);
    expect((await today(groupId, ira.auth)).day.vote).toMatchObject({ myVote: 1, total: 2 });
    expect((await fixture.api().post(`/groups/${groupId}/vote/close`).set('authorization', ira.auth)).status).toBe(403);
    expect((await fixture.api().post(`/groups/${groupId}/vote/close`).set('authorization', owner)).status).toBe(204);

    const after = await today(groupId, ira.auth);
    expect(after.day.state).toBe('open');
    expect(after.day.task.title.uk).toBeTruthy();
    expect(after.day.vote).toMatchObject({ winnerIndex: 1, counts: [0, 2, 0] });
    expect((await vote(groupId, ira.auth, { option: 0 })).body.message).toBe('vote_closed');
  });

  it('should refuse a bad body, a card out of range and a missing session', async () => {
    const { groupId, ira } = await votingGame();
    expect((await vote(groupId, ira.auth, { option: 'one' })).status).toBe(400);
    expect((await vote(groupId, ira.auth, { option: 7 })).body.message).toBe('invalid_option');
    expect((await fixture.api().post(`/groups/${groupId}/vote`).send({ option: 0 })).status).toBe(401);
  });

  it('should keep an organizer who plays from showing their own card on the big screen', async () => {
    const game = await fixture.startedGame({ mode: 'vote', playsToo: true });
    expect((await vote(game.groupId, game.owner, { option: 2 })).status).toBe(204);
    expect((await today(game.groupId, game.owner)).day.vote.myVote).toBe(2);
    const issued = await fixture
      .api()
      .post(`/groups/${game.groupId}/screen`)
      .set('authorization', game.owner)
      .expect(201);
    const screen = await fixture
      .api()
      .get(`/screen/${(issued.body.url as string).split('/screen/')[1]}`)
      .expect(200);
    expect(screen.body.today.day.vote.options).toHaveLength(3);
    expect(screen.body.today.day.vote.myVote).toBeUndefined();
    expect(screen.body.today.day.canCloseVote).toBeUndefined();
    expect(screen.body.today.day.myPair).toBeUndefined();
  });
});
