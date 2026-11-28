import { INestApplication } from '@nestjs/common';
import {
  GROUPS,
  MEMBERS,
  NOTIFICATIONS,
  NotificationRepository,
  ORGANIZERS,
  SESSIONS,
  SessionRepository,
  SUBMISSIONS,
} from '../src/data/repositories';
import { organizerKey } from '../src/notifications/notification-kinds';
import { MemoryPhotoStore, PHOTO_STORE } from '../src/photos/photo-store';
import { RealtimeGameEvents } from '../src/game/game-events';
import { nextRetentionCheck } from '../src/retention/retention';
import { RetentionService } from '../src/retention/retention.service';
import { gameFixture } from './game-fixture';
import { FakeFirebase, createTestApp } from './test-app';

const hour = 60 * 60 * 1000;

/** The session id inside a `Bearer <jwt>` header; reading it needs no key. */
const sessionIdOf = (auth: string): string =>
  (JSON.parse(Buffer.from(auth.split('.')[1], 'base64url').toString()) as { sid: string }).sid;

describe('Group deletion and retention', () => {
  let app: INestApplication;
  const firebase = new FakeFirebase();
  let fixture: ReturnType<typeof gameFixture>;
  let retention: RetentionService;

  beforeAll(async () => {
    app = await createTestApp({ firebase });
    fixture = gameFixture(app, firebase);
    retention = app.get(RetentionService);
  });

  afterAll(async () => {
    await app.close();
  });

  async function playedGroup() {
    const game = await fixture.startedGame();
    const ira = await fixture.join(game.token, 'Ira');
    await fixture.submit(game.groupId, ira).then((r) => expect(r.status).toBe(201));
    return { ...game, ira };
  }

  const request = (groupId: string, auth: string) =>
    fixture.api().post(`/groups/${groupId}/deletion`).set('authorization', auth);

  it('should keep the group usable during the grace period and tell the members', async () => {
    const { owner, groupId, ira } = await playedGroup();

    const response = await request(groupId, owner).expect(201);
    const asMember = await fixture.api().get(`/groups/${groupId}`).set('authorization', ira.auth).expect(200);

    expect(asMember.body.deletion.executeAt).toBe(response.body.executeAt);
    expect(new Date(response.body.executeAt).getTime() - Date.now()).toBeGreaterThan(23 * hour);
    await retention.run(new Date(Date.now() + 23 * hour));
    expect(await app.get(GROUPS).get(groupId)).toBeDefined();
  });

  it('should keep the original deadline when the request is repeated', async () => {
    const { owner, groupId } = await playedGroup();
    const first = await request(groupId, owner).expect(201);
    const second = await request(groupId, owner).expect(201);
    expect(second.body.executeAt).toBe(first.body.executeAt);
  });

  it('should restore the group when the organizer cancels in time', async () => {
    const { owner, groupId, ira } = await playedGroup();
    await request(groupId, owner).expect(201);
    await fixture.api().delete(`/groups/${groupId}/deletion`).set('authorization', owner).expect(204);

    await retention.run(new Date(Date.now() + 25 * hour));

    expect(await app.get(GROUPS).get(groupId)).toMatchObject({ id: groupId });
    expect((await app.get(GROUPS).get(groupId))?.deletion).toBeUndefined();
    await fixture.api().get(`/groups/${groupId}`).set('authorization', ira.auth).expect(200);
  });

  it('should refuse a cancel when nothing was requested, and refuse members and strangers', async () => {
    const { owner, groupId, ira } = await playedGroup();
    await fixture.api().delete(`/groups/${groupId}/deletion`).set('authorization', owner).expect(409);
    await request(groupId, ira.auth).expect(403);
    const other = await fixture.startedGame();
    await request(groupId, other.owner).expect(403);
  });

  it('should erase everything of the group after the grace period', async () => {
    const { owner, groupId, ira } = await playedGroup();
    await request(groupId, owner).expect(201);
    const files = app.get<MemoryPhotoStore>(PHOTO_STORE);
    const before = files.size;
    expect(before).toBeGreaterThan(0);

    await retention.run(new Date(Date.now() + 25 * hour));

    expect(files.size).toBeLessThan(before);

    expect(await app.get(GROUPS).get(groupId)).toBeUndefined();
    expect(await app.get(MEMBERS).list(groupId)).toEqual([]);
    expect(await app.get(SUBMISSIONS).get(groupId, 0, ira.memberId)).toBeUndefined();
    expect(await app.get(NOTIFICATIONS).list(groupId, ira.memberId, 50)).toEqual([]);
    await fixture.api().get(`/groups/${groupId}`).set('authorization', ira.auth).expect(401);
    expect(await app.get<SessionRepository>(SESSIONS).get(sessionIdOf(ira.auth))).toBeUndefined();
  });

  it('should leave the files and data of other groups alone', async () => {
    const gone = await playedGroup();
    const kept = await playedGroup();
    await request(gone.groupId, gone.owner).expect(201);

    await retention.run(new Date(Date.now() + 25 * hour));

    expect(await app.get(GROUPS).get(kept.groupId)).toBeDefined();
    expect(await app.get(SUBMISSIONS).get(kept.groupId, 0, kept.ira.memberId)).toBeDefined();
  });

  describe('account deletion', () => {
    it('should erase the account and every group the organizer owns', async () => {
      const first = await playedGroup();
      const uid = [...firebase.users.keys()].pop() as string;
      const owner = first.owner;
      const secondCreated = await fixture
        .api()
        .post('/groups')
        .set('authorization', owner)
        .send({ name: 'Second', timezone: 'Europe/Kyiv', playsToo: false })
        .expect(201);
      const secondId = secondCreated.body.group.id as string;

      await fixture.api().delete('/me/account').set('authorization', owner).expect(204);

      expect(await app.get(GROUPS).get(first.groupId)).toBeUndefined();
      expect(await app.get(GROUPS).get(secondId)).toBeUndefined();
      expect(await app.get(ORGANIZERS).get(uid)).toBeUndefined();
      expect(firebase.deleted).toContain(uid);
      await fixture.api().get('/groups').set('authorization', owner).expect(401);
      expect(await app.get<SessionRepository>(SESSIONS).get(sessionIdOf(owner))).toBeUndefined();
      await fixture.api().get(`/groups/${first.groupId}`).set('authorization', first.ira.auth).expect(401);
    });

    it('should leave other organizers’ groups alone', async () => {
      const mine = await playedGroup();
      const theirs = await playedGroup();

      await fixture.api().delete('/me/account').set('authorization', mine.owner).expect(204);

      expect(await app.get(GROUPS).get(theirs.groupId)).toBeDefined();
    });

    it('should refuse a member session', async () => {
      const { ira } = await playedGroup();
      await fixture.api().delete('/me/account').set('authorization', ira.auth).expect(403);
    });
  });

  describe('automatic erase after the game', () => {
    // Kyiv is UTC+2 in winter: the last day (12-07) ends at 12-07 22:00 UTC, +30 days is 01-06 22:00 UTC.
    async function finishedGroup() {
      const { owner, groupId, ira } = await playedGroup();
      const group = (await app.get(GROUPS).get(groupId))!;
      const finished = {
        ...group,
        status: 'finished' as const,
        game: { ...group.game!, startDate: '2026-12-01', days: 7 },
      };
      // What the game engine writes when the last day is revealed.
      await app.get(GROUPS).update(groupId, {
        status: finished.status,
        game: finished.game,
        retentionCheckAt: nextRetentionCheck(finished),
      });
      return { owner, groupId, ira, uid: group.ownerUid };
    }
    const bell = async (groupId: string, uid: string) =>
      (await app.get<NotificationRepository>(NOTIFICATIONS).list(groupId, organizerKey(uid), 50)).filter(
        (n) => n.kind === 'retention_warning',
      );

    // 30 days end at 01-06 22:00 UTC, but the first warning (12-31 08:00 UTC) earns a full 7 days: 01-07 08:00.
    it('should erase 7 days after the first warning when that is later than day 30', async () => {
      const { groupId } = await finishedGroup();
      await retention.run(new Date('2026-12-31T08:00:00Z'));
      await retention.run(new Date('2027-01-06T08:00:00Z'));

      await retention.run(new Date('2027-01-06T22:00:00Z'));
      await retention.run(new Date('2027-01-07T07:59:00Z'));
      expect(await app.get(GROUPS).get(groupId)).toBeDefined();

      await retention.run(new Date('2027-01-07T08:00:00Z'));
      expect(await app.get(GROUPS).get(groupId)).toBeUndefined();
    });

    it('should warn the organizer once at 7 days and once at 1 day', async () => {
      const { groupId, uid } = await finishedGroup();

      await retention.run(new Date('2026-12-30T10:00:00Z'));
      expect(await bell(groupId, uid)).toHaveLength(0);

      await retention.run(new Date('2026-12-31T08:00:00Z'));
      await retention.run(new Date('2026-12-31T09:00:00Z'));
      expect((await bell(groupId, uid)).map((n) => n.count)).toEqual([7]);

      await retention.run(new Date('2027-01-06T08:00:00Z'));
      await retention.run(new Date('2027-01-06T09:00:00Z'));
      expect((await bell(groupId, uid)).map((n) => n.count).sort()).toEqual([1, 7]);
    });

    it('should show every member the erase date once the first warning went out, live', async () => {
      const { groupId, ira } = await finishedGroup();
      const view = async () =>
        (await fixture.api().get(`/groups/${groupId}`).set('authorization', ira.auth).expect(200)).body;
      expect((await view()).autoEraseAt).toBeUndefined();
      const publish = jest.spyOn(app.get(RealtimeGameEvents), 'publish');
      try {
        await retention.run(new Date('2026-12-31T08:00:00Z'));
        expect(publish).toHaveBeenCalledWith(groupId, 'group.retention', {
          autoEraseAt: '2027-01-07T08:00:00.000Z',
        });
      } finally {
        publish.mockRestore();
      }
      expect((await view()).autoEraseAt).toBe('2027-01-07T08:00:00.000Z');
      expect((await view()).retention).toBeUndefined();
    });

    it('should never erase a group whose organizer was not warned', async () => {
      const { groupId, uid } = await finishedGroup();

      await retention.run(new Date('2027-03-01T09:00:00Z'));

      expect(await app.get(GROUPS).get(groupId)).toBeDefined();
      expect((await bell(groupId, uid)).map((n) => n.count)).toEqual([7]);
    });

    it('should erase a late group 7 days after the first warning, with the one-day warning between', async () => {
      const { groupId, uid } = await finishedGroup();

      await retention.run(new Date('2027-01-06T09:00:00Z'));
      await retention.run(new Date('2027-01-06T22:00:00Z'));
      expect(await app.get(GROUPS).get(groupId)).toBeDefined();
      expect((await bell(groupId, uid)).map((n) => n.count)).toEqual([7]);

      await retention.run(new Date('2027-01-12T08:59:00Z'));
      expect((await bell(groupId, uid)).map((n) => n.count)).toEqual([7]);
      await retention.run(new Date('2027-01-12T09:00:00Z'));
      expect((await bell(groupId, uid)).map((n) => n.count).sort()).toEqual([1, 7]);

      await retention.run(new Date('2027-01-13T08:59:00Z'));
      expect(await app.get(GROUPS).get(groupId)).toBeDefined();
      await retention.run(new Date('2027-01-13T09:00:00Z'));
      expect(await app.get(GROUPS).get(groupId)).toBeUndefined();
    });

    it('should not erase when the last warning could not be recorded', async () => {
      const { groupId } = await finishedGroup();
      await retention.run(new Date('2026-12-31T08:00:00Z'));
      const store = app.get<NotificationRepository>(NOTIFICATIONS);
      const spy = jest.spyOn(store, 'addOnce').mockRejectedValue(new Error('down'));
      try {
        await retention.run(new Date('2027-01-06T08:00:00Z'));
        await retention.run(new Date('2027-01-06T22:00:00Z'));
      } finally {
        spy.mockRestore();
      }
      expect(await app.get(GROUPS).get(groupId)).toBeDefined();
    });

    it('should warn about and erase a draft that never started, by the same rule', async () => {
      const uid = `draft-${Math.random().toString(36).slice(2)}`;
      firebase.users.set(uid, { uid, email: `${uid}@example.com`, name: 'Owner', provider: 'google.com' });
      const signIn = await fixture.api().post('/auth/organizer').send({ idToken: uid });
      const created = await fixture
        .api()
        .post('/groups')
        .set('authorization', `Bearer ${signIn.body.accessToken}`)
        .send({ name: 'Never played', timezone: 'Europe/Kyiv' })
        .expect(201);
      const groupId = created.body.group.id as string;
      const draft = (await app.get(GROUPS).get(groupId))!;
      const firstAt = draft.retentionCheckAt!;
      expect(firstAt.getTime() - draft.createdAt.getTime()).toBeGreaterThan(22 * 24 * hour);

      await retention.run(new Date(firstAt.getTime() - 1));
      expect((await bell(groupId, draft.ownerUid)).map((n) => n.count)).toEqual([]);
      await retention.run(firstAt);
      const lastAt = (await app.get(GROUPS).get(groupId))!.retentionCheckAt!;
      await retention.run(lastAt);
      expect((await bell(groupId, draft.ownerUid)).map((n) => n.count).sort()).toEqual([1, 7]);

      const eraseAt = (await app.get(GROUPS).get(groupId))!.retentionCheckAt!;
      await retention.run(new Date(eraseAt.getTime() - 1));
      expect(await app.get(GROUPS).get(groupId)).toBeDefined();
      await retention.run(eraseAt);
      expect(await app.get(GROUPS).get(groupId)).toBeUndefined();
    });

    it('should not touch a game that is still running', async () => {
      const { groupId } = await playedGroup();
      await retention.run(new Date('2030-01-01T00:00:00Z'));
      expect(await app.get(GROUPS).get(groupId)).toBeDefined();
    });
  });

  it('should be safe to run the erase twice', async () => {
    const { owner, groupId } = await playedGroup();
    await request(groupId, owner).expect(201);
    await retention.purge(groupId);
    await expect(retention.purge(groupId)).resolves.toBeUndefined();
    expect(await app.get(SESSIONS).get('none')).toBeUndefined();
  });
});
