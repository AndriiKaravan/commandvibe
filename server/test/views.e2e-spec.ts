import { INestApplication } from '@nestjs/common';
import { gameFixture } from './game-fixture';
import { FakeFirebase, createTestApp } from './test-app';

describe('Photo views', () => {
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

  const view = (groupId: string, auth: string, authorId: string) =>
    fixture.api().post(`/groups/${groupId}/days/0/submissions/${authorId}/view`).set('authorization', auth);
  const day = async (groupId: string, auth: string) =>
    (await fixture.api().get(`/groups/${groupId}/days/0/submissions`).set('authorization', auth)).body;

  async function threePlayers() {
    const game = await fixture.startedGame();
    const players = [];
    for (const name of ['Ira', 'Taras', 'Olya']) {
      const player = await fixture.join(game.token, name);
      expect((await fixture.submit(game.groupId, player)).status).toBe(201);
      players.push(player);
    }
    return { ...game, players };
  }

  it('should show only the author who opened the photo, once each', async () => {
    const { groupId, owner, players } = await threePlayers();
    const [ira, taras, olya] = players;
    expect((await view(groupId, taras.auth, ira.memberId)).status).toBe(204);
    await view(groupId, taras.auth, ira.memberId);
    await view(groupId, olya.auth, ira.memberId);
    await view(groupId, ira.auth, ira.memberId);
    await view(groupId, owner, ira.memberId);

    expect((await day(groupId, ira.auth)).mine.views).toEqual({ count: 2, total: 2, names: ['Taras', 'Olya'] });
    const seenByTaras = (await day(groupId, taras.auth)).items.find(
      (item: { memberId: string }) => item.memberId === ira.memberId,
    );
    expect(seenByTaras.views).toBeUndefined();
    const seenByOwner = (await day(groupId, owner)).items.find(
      (item: { memberId: string }) => item.memberId === ira.memberId,
    );
    expect(seenByOwner.views).toBeUndefined();
  });

  it('should keep only the count when the organizer hides who looked', async () => {
    const { groupId, owner, players } = await threePlayers();
    const [ira, taras] = players;
    await view(groupId, taras.auth, ira.memberId);
    await fixture
      .api()
      .patch(`/groups/${groupId}/settings`)
      .set('authorization', owner)
      .send({ viewerNames: false })
      .expect(204);
    expect((await day(groupId, ira.auth)).mine.views).toEqual({ count: 1, total: 2 });
  });

  it('should not count a look at a blurred photo and refuse a missing session', async () => {
    const game = await fixture.startedGame();
    const ira = await fixture.join(game.token, 'Ira');
    const taras = await fixture.join(game.token, 'Taras');
    await fixture.submit(game.groupId, ira);
    await view(game.groupId, taras.auth, ira.memberId);
    expect((await day(game.groupId, ira.auth)).mine.views).toEqual({ count: 0, total: 1, names: [] });
    expect((await fixture.api().post(`/groups/${game.groupId}/days/0/submissions/${ira.memberId}/view`)).status).toBe(
      401,
    );
  });
});
