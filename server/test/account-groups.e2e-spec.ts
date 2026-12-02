import { INestApplication } from '@nestjs/common';
import { gameFixture } from './game-fixture';
import { FakeFirebase, createTestApp } from './test-app';

describe('A member coming back without a link', () => {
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

  let counter = 0;
  const account = (provider = 'google.com') => {
    const uid = `acc-${provider}-${++counter}`;
    firebase.users.set(uid, { uid, email: `${uid}@example.com`, provider });
    return uid;
  };
  const link = (groupId: string, auth: string, idToken: string) =>
    fixture.api().post(`/groups/${groupId}/me/account`).set('authorization', auth).send({ idToken });
  const groups = (idToken: string) => fixture.api().post('/join/account/groups').send({ idToken });
  const enter = (idToken: string, groupId: string) =>
    fixture.api().post('/join/account/enter').send({ idToken, groupId });

  it('should list only the groups where this account is linked, with the member name', async () => {
    const mine = await fixture.startedGame();
    const other = await fixture.startedGame();
    const ira = await fixture.join(mine.token, 'Ira');
    const taras = await fixture.join(other.token, 'Taras');
    const google = account();
    const stranger = account();
    await link(mine.groupId, ira.auth, google);
    await link(other.groupId, taras.auth, stranger);

    const response = await groups(google);

    expect(response.status).toBe(200);
    expect(response.body.groups).toEqual([
      { groupId: mine.groupId, groupName: expect.any(String), displayName: 'Ira' },
    ]);
    expect(JSON.stringify(response.body)).not.toContain(other.groupId);
    expect(JSON.stringify(response.body)).not.toContain(google);
  });

  it('should answer an empty list for an account linked nowhere', async () => {
    const response = await groups(account());

    expect(response.status).toBe(200);
    expect(response.body.groups).toEqual([]);
  });

  it('should enter a chosen group, and refuse a group of somebody else', async () => {
    const mine = await fixture.startedGame();
    const other = await fixture.startedGame();
    const ira = await fixture.join(mine.token, 'Ira');
    const google = account('apple.com');
    await link(mine.groupId, ira.auth, google);

    const signedIn = await enter(google, mine.groupId);
    const refused = await enter(google, other.groupId);

    expect(signedIn.status).toBe(201);
    expect(signedIn.body.member).toMatchObject({ id: ira.memberId, displayName: 'Ira' });
    expect(signedIn.body.accessToken).toEqual(expect.any(String));
    expect(refused.status).toBe(404);
    expect(refused.body.message).toBe('account_unlinked');
  });

  it('should keep working after the organizer replaced the invite link', async () => {
    const mine = await fixture.startedGame();
    const ira = await fixture.join(mine.token, 'Ira');
    const google = account();
    await link(mine.groupId, ira.auth, google);
    const rotated = await fixture.api().post(`/groups/${mine.groupId}/invite/rotate`).set('authorization', mine.owner);
    expect(rotated.status).toBeLessThan(300);

    expect((await groups(google)).body.groups).toHaveLength(1);
    expect((await enter(google, mine.groupId)).status).toBe(201);
    // The session the member already had is not ended by a new invite link.
    await fixture.api().get(`/groups/${mine.groupId}/today`).set('authorization', ira.auth).expect(200);
  });

  it('should not show a group the member was removed from', async () => {
    const mine = await fixture.startedGame();
    const ira = await fixture.join(mine.token, 'Ira');
    const google = account();
    await link(mine.groupId, ira.auth, google);
    const removed = await fixture
      .api()
      .post(`/groups/${mine.groupId}/members/${ira.memberId}/remove`)
      .set('authorization', mine.owner);
    expect(removed.status).toBeLessThan(300);
    // The unused sign-in record is deleted with the member; signing in again makes it anew.
    firebase.users.set(google, { uid: google, email: `${google}@example.com`, provider: 'google.com' });

    expect((await groups(google)).body.groups).toEqual([]);
    expect((await enter(google, mine.groupId)).status).toBe(404);
  });

  it('should refuse a sign-in that is not Google or Apple, and no token at all', async () => {
    expect((await groups(account('password'))).body.message).toBe('provider_not_supported');
    expect((await groups('not-a-token')).status).toBe(401);
    expect((await fixture.api().post('/join/account/groups').send({})).status).toBeGreaterThanOrEqual(400);
  });
});
