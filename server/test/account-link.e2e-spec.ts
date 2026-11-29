import { INestApplication } from '@nestjs/common';
import { gameFixture } from './game-fixture';
import { FakeFirebase, createTestApp } from './test-app';

describe('Member account link', () => {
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

  const account = (uid: string, provider = 'google.com') => {
    firebase.users.set(uid, { uid, email: `${uid}@example.com`, provider });
    return uid;
  };
  const link = (groupId: string, auth: string, idToken: string) =>
    fixture.api().post(`/groups/${groupId}/me/account`).set('authorization', auth).send({ idToken });
  const login = (token: string, idToken: string) => fixture.api().post('/join/account').send({ token, idToken });

  it('should sign a linked member in from a new device without the PIN', async () => {
    const game = await fixture.startedGame();
    const ira = await fixture.join(game.token, 'Ira');
    const google = account(`g-${Math.random()}`);
    expect((await link(game.groupId, ira.auth, google)).status).toBe(204);
    expect((await fixture.api().get(`/groups/${game.groupId}/me/account`).set('authorization', ira.auth)).body).toEqual(
      { provider: 'google' },
    );

    const signedIn = await login(game.token, google);
    expect(signedIn.status).toBe(201);
    expect(signedIn.body.member).toMatchObject({ id: ira.memberId, displayName: 'Ira' });
    expect(signedIn.body.accessToken).toEqual(expect.any(String));
    expect(JSON.stringify(signedIn.body)).not.toContain(google);
  });

  it('should keep one account to one member of a group and refuse other providers', async () => {
    const game = await fixture.startedGame();
    const ira = await fixture.join(game.token, 'Ira');
    const taras = await fixture.join(game.token, 'Taras');
    const apple = account(`a-${Math.random()}`, 'apple.com');
    expect((await link(game.groupId, ira.auth, apple)).status).toBe(204);
    expect((await link(game.groupId, taras.auth, apple)).body.message).toBe('account_taken');
    const email = account(`e-${Math.random()}`, 'password');
    expect((await link(game.groupId, taras.auth, email)).body.message).toBe('provider_not_supported');
    expect((await link(game.groupId, taras.auth, 'not-a-token')).status).toBe(401);
    expect((await link(game.groupId, game.owner, apple)).status).toBe(403);
  });

  it('should drop the link when the member unlinks, the PIN is reset or the member is removed', async () => {
    const game = await fixture.startedGame();
    const ira = await fixture.join(game.token, 'Ira');
    const google = account(`g-${Math.random()}`);
    await link(game.groupId, ira.auth, google);
    expect(
      (await fixture.api().delete(`/groups/${game.groupId}/me/account`).set('authorization', ira.auth)).status,
    ).toBe(204);
    expect((await login(game.token, google)).body.message).toBe('account_unlinked');

    await link(game.groupId, ira.auth, google);
    await fixture
      .api()
      .post(`/groups/${game.groupId}/members/${ira.memberId}/reset-pin`)
      .set('authorization', game.owner)
      .expect(204);
    expect((await login(game.token, google)).status).toBe(404);

    const taras = await fixture.join(game.token, 'Taras');
    const other = account(`g-${Math.random()}`);
    await link(game.groupId, taras.auth, other);
    await fixture
      .api()
      .post(`/groups/${game.groupId}/members/${taras.memberId}/remove`)
      .set('authorization', game.owner)
      .expect(204);
    expect((await login(game.token, other)).status).toBe(404);
  });
});
