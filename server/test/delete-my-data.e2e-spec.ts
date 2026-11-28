import { INestApplication } from '@nestjs/common';
import { COMMENTS, LIKES, MEMBERS, NOTIFICATIONS, SUBMISSIONS } from '../src/data/repositories';
import { PUSH_TOKEN_STORE } from '../src/notifications/push-messaging';
import { gameFixture } from './game-fixture';
import { FakeFirebase, createTestApp } from './test-app';

describe('Delete my data', () => {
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

  const remove = (groupId: string, auth: string) =>
    fixture.api().delete(`/groups/${groupId}/me`).set('authorization', auth);

  async function twoPlayers() {
    const game = await fixture.startedGame();
    const ira = await fixture.join(game.token, 'Ira');
    const taras = await fixture.join(game.token, 'Taras');
    await fixture.submit(game.groupId, ira);
    await fixture.submit(game.groupId, taras);
    return { ...game, ira, taras };
  }

  it('should erase the member’s photo, comments, likes, notifications and devices and anonymise the record', async () => {
    const { groupId, ira, taras } = await twoPlayers();
    await fixture
      .api()
      .post(`/groups/${groupId}/days/0/submissions/${taras.memberId}/comments`)
      .set('authorization', ira.auth)
      .send({ text: 'mine' })
      .expect(201);
    await fixture
      .api()
      .put(`/groups/${groupId}/days/0/submissions/${taras.memberId}/like`)
      .set('authorization', ira.auth)
      .expect(204);
    await fixture
      .api()
      .put('/me/push-token')
      .set('authorization', ira.auth)
      .send({ token: 'tok-ira', platform: 'ios' });

    expect((await remove(groupId, ira.auth)).status).toBe(204);

    expect(await app.get(SUBMISSIONS).get(groupId, 0, ira.memberId)).toBeUndefined();
    expect(await app.get(COMMENTS).listForPhoto(groupId, 0, taras.memberId)).toEqual([]);
    expect(await app.get(LIKES).listByDay(groupId, 0)).toEqual([]);
    expect(await app.get(NOTIFICATIONS).list(groupId, ira.memberId, 50)).toEqual([]);
    expect(
      await app.get<{ tokensOf(ids: string[]): Promise<string[]> }>(PUSH_TOKEN_STORE).tokensOf([`m:${ira.memberId}`]),
    ).toEqual([]);
    const member = await app.get(MEMBERS).get(groupId, ira.memberId);
    expect(member).toMatchObject({ status: 'removed', displayName: 'Учасник видалений' });
  });

  it('should leave other members and their photos alone', async () => {
    const { groupId, ira, taras } = await twoPlayers();
    expect((await remove(groupId, ira.auth)).status).toBe(204);
    expect(await app.get(SUBMISSIONS).get(groupId, 0, taras.memberId)).toBeDefined();
    const rating = await fixture.api().get(`/groups/${groupId}/standings`).set('authorization', taras.auth);
    expect(rating.body.items.map((i: { memberId: string }) => i.memberId)).toEqual([taras.memberId]);
  });

  it('should end the member’s sessions', async () => {
    const { groupId, ira } = await twoPlayers();
    expect((await remove(groupId, ira.auth)).status).toBe(204);
    expect((await remove(groupId, ira.auth)).status).toBe(401);
    expect((await fixture.api().get('/me').set('authorization', ira.auth)).status).toBe(401);
  });

  it('should free the name for someone else', async () => {
    const { groupId, token, ira } = await twoPlayers();
    expect((await remove(groupId, ira.auth)).status).toBe(204);
    const again = await fixture
      .api()
      .post('/join')
      .send({ consent: { version: 'test' }, token, displayName: 'Ira' });
    expect(again.status).toBe(201);
  });

  it('should refuse an organizer and another group’s member', async () => {
    const one = await fixture.startedGame();
    const other = await fixture.startedGame();
    const ira = await fixture.join(one.token, 'Ira');
    expect((await remove(one.groupId, one.owner)).status).toBe(403);
    expect((await remove(other.groupId, ira.auth)).status).toBe(403);
    expect((await fixture.api().delete(`/groups/${one.groupId}/me`)).status).toBe(401);
  });

  it('should store the consent a joining client sends and refuse a join without it', async () => {
    const game = await fixture.startedGame();
    const withConsent = await fixture
      .api()
      .post('/join')
      .send({ token: game.token, displayName: 'Ana', consent: { version: '2026-12' } });
    expect(withConsent.status).toBe(201);
    for (const consent of [undefined, {}, { version: '' }, { version: 7 }, { version: 'x'.repeat(33) }]) {
      const refused = await fixture.api().post('/join').send({ token: game.token, displayName: 'Bob', consent });
      expect(refused.status).toBe(422);
      expect(refused.body.message).toBe('consent_required');
    }
    expect(await app.get(MEMBERS).findByName(game.groupId, 'bob')).toBeUndefined();
    const stored = await app.get(MEMBERS).get(game.groupId, withConsent.body.member.id);
    expect(stored?.consent?.version).toBe('2026-12');
    expect(typeof stored?.consent?.at.getTime()).toBe('number');
  });
});
