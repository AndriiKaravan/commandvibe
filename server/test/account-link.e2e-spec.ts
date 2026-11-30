import { INestApplication } from '@nestjs/common';
import { GROUPS } from '../src/data/repositories';
import { RetentionService } from '../src/retention/retention.service';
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
    // The unlink deleted the Auth record: the old token is refused, signing in again makes a new account.
    expect((await login(game.token, google)).status).toBe(401);
    const again = account(`g-${Math.random()}`);
    expect((await login(game.token, again)).body.message).toBe('account_unlinked');
    await link(game.groupId, ira.auth, again);
    await fixture
      .api()
      .post(`/groups/${game.groupId}/members/${ira.memberId}/reset-pin`)
      .set('authorization', game.owner)
      .expect(204);
    expect((await login(game.token, again)).status).toBe(401);

    const taras = await fixture.join(game.token, 'Taras');
    const other = account(`g-${Math.random()}`);
    await link(game.groupId, taras.auth, other);
    await fixture
      .api()
      .post(`/groups/${game.groupId}/members/${taras.memberId}/remove`)
      .set('authorization', game.owner)
      .expect(204);
    expect((await login(game.token, other)).status).toBe(401);
  });

  describe('Firebase Auth record', () => {
    const unlink = (groupId: string, auth: string) =>
      fixture.api().delete(`/groups/${groupId}/me/account`).set('authorization', auth).expect(204);

    it('should be deleted when the member unlinks and nothing else uses the account', async () => {
      const game = await fixture.startedGame();
      const ira = await fixture.join(game.token, 'Ira');
      const google = account(`g-${Math.random()}`);
      await link(game.groupId, ira.auth, google);
      await unlink(game.groupId, ira.auth);
      expect(firebase.deleted).toContain(google);
    });

    it('should stay while the account is linked to a member of another group', async () => {
      const first = await fixture.startedGame();
      const second = await fixture.startedGame();
      const iraFirst = await fixture.join(first.token, 'Ira');
      const iraSecond = await fixture.join(second.token, 'Ira');
      const google = account(`g-${Math.random()}`);
      await link(first.groupId, iraFirst.auth, google);
      await link(second.groupId, iraSecond.auth, google);

      await unlink(first.groupId, iraFirst.auth);
      expect(firebase.deleted).not.toContain(google);
      await unlink(second.groupId, iraSecond.auth);
      expect(firebase.deleted).toContain(google);
    });

    it("should stay when the account is an organizer's sign-in", async () => {
      const game = await fixture.startedGame();
      const other = await fixture.startedGame();
      const ownerUid = (await app.get(GROUPS).get(other.groupId))!.ownerUid;
      const ira = await fixture.join(game.token, 'Ira');
      await link(game.groupId, ira.auth, ownerUid);
      await unlink(game.groupId, ira.auth);
      expect(firebase.deleted).not.toContain(ownerUid);
    });

    it('should be deleted when the member is removed, resets the PIN or deletes their data', async () => {
      const game = await fixture.startedGame();
      const [removed, reset, erased] = await Promise.all(
        ['Ira', 'Oleh', 'Maria'].map((name) => fixture.join(game.token, name)),
      );
      const uids = [removed, reset, erased].map(() => account(`g-${Math.random()}`));
      await link(game.groupId, removed.auth, uids[0]);
      await link(game.groupId, reset.auth, uids[1]);
      await link(game.groupId, erased.auth, uids[2]);

      const members = `/groups/${game.groupId}/members`;
      await fixture.api().post(`${members}/${removed.memberId}/remove`).set('authorization', game.owner).expect(204);
      await fixture.api().post(`${members}/${reset.memberId}/reset-pin`).set('authorization', game.owner).expect(204);
      await fixture.api().delete(`/groups/${game.groupId}/me`).set('authorization', erased.auth).expect(204);
      expect(firebase.deleted).toEqual(expect.arrayContaining(uids));
    });

    it('should be deleted with the group that held the link', async () => {
      const game = await fixture.startedGame();
      const ira = await fixture.join(game.token, 'Ira');
      const google = account(`g-${Math.random()}`);
      await link(game.groupId, ira.auth, google);
      await app.get(RetentionService).purge(game.groupId);
      expect(firebase.deleted).toContain(google);
    });
  });
});
