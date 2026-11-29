import { INestApplication } from '@nestjs/common';
import { gameFixture } from './game-fixture';
import { FakeFirebase, createTestApp } from './test-app';

const kyivToday = new Intl.DateTimeFormat('en-CA', { timeZone: 'Europe/Kyiv' }).format(new Date());

describe('Meeting mode and the big screen', () => {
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

  const api = () => fixture.api();

  /** A game in meeting mode whose first day is due now, with three players. */
  async function meetingGame() {
    const uid = `org-${Math.random().toString(36).slice(2)}`;
    firebase.users.set(uid, { uid, email: `${uid}@example.com`, name: 'Owner', provider: 'google.com' });
    const owner = `Bearer ${(await api().post('/auth/organizer').send({ idToken: uid })).body.accessToken}`;
    const created = await api()
      .post('/groups')
      .set('authorization', owner)
      .send({ name: 'Офіс', timezone: 'Europe/Kyiv', playsToo: false });
    const groupId = created.body.group.id as string;
    const token = (created.body.inviteUrl as string).split('/j/')[1];
    await api()
      .put(`/groups/${groupId}/game`)
      .set('authorization', owner)
      .send({ startDate: kyivToday, days: 7, openTime: '00:00', mode: 'meeting', categories: ['home'] })
      .expect(200);
    const players = [];
    for (const name of ['Ira', 'Oleh', 'Maria']) {
      players.push(await fixture.join(token, name));
    }
    return { owner, groupId, players };
  }

  const today = async (groupId: string, auth: string) =>
    (await api().get(`/groups/${groupId}/today`).set('authorization', auth).expect(200)).body;

  describe('meeting mode', () => {
    it('should wait for the organizer to start the people wheel', async () => {
      const { groupId, players } = await meetingGame();
      const shown = await today(groupId, players[0].auth);
      expect(shown.day.state).toBe('picking');
      expect(shown.day.pickerMemberId).toBeUndefined();
      expect(shown.day.task).toBeUndefined();
      expect(shown.day.canStartWheel).toBeUndefined();
    });

    it('should tell only the organizer that the people wheel can start', async () => {
      const { owner, groupId } = await meetingGame();
      expect((await today(groupId, owner)).day.canStartWheel).toBe(true);
      await api().post(`/groups/${groupId}/roulette/pick-member`).set('authorization', owner).expect(201);
      expect((await today(groupId, owner)).day.canStartWheel).toBeUndefined();
    });

    it('should pick a player on the organizer’s word and let only that player spin', async () => {
      const { owner, groupId, players } = await meetingGame();
      await api().post(`/groups/${groupId}/roulette/pick-member`).set('authorization', players[0].auth).expect(403);

      const picked = await api().post(`/groups/${groupId}/roulette/pick-member`).set('authorization', owner);
      expect(picked.status).toBe(201);
      await api().post(`/groups/${groupId}/roulette/pick-member`).set('authorization', owner).expect(409);

      const shown = await today(groupId, players[0].auth);
      const pickerId = shown.day.pickerMemberId as string;
      expect(players.map((p) => p.memberId)).toContain(pickerId);
      expect(shown.day.memberSpin.candidates.map((c: { memberId: string }) => c.memberId)).toContain(pickerId);
      const winner = shown.day.memberSpin.candidates[shown.day.memberSpin.winnerIndex];
      expect(winner.memberId).toBe(pickerId);
      expect(typeof winner.displayName).toBe('string');

      const picker = players.find((p) => p.memberId === pickerId)!;
      const other = players.find((p) => p.memberId !== pickerId)!;
      await api().post(`/groups/${groupId}/roulette/spin`).set('authorization', other.auth).expect(403);
      await api().post(`/groups/${groupId}/roulette/spin`).set('authorization', picker.auth).expect(204);
    });
  });

  describe('big screen', () => {
    it('should give the organizer a read-only link that works without signing in', async () => {
      const { owner, groupId, players } = await meetingGame();
      await api().post(`/groups/${groupId}/screen`).set('authorization', players[0].auth).expect(403);
      const issued = await api().post(`/groups/${groupId}/screen`).set('authorization', owner).expect(201);
      const token = (issued.body.url as string).split('/screen/')[1];
      expect(token).toMatch(/^[a-f0-9]+\.[A-Za-z0-9_-]{22}$/);

      const screen = await api().get(`/screen/${token}`).expect(200);
      expect(screen.body.groupName).toBe('Офіс');
      expect(screen.body.today.day.state).toBe('picking');
      expect(screen.body.today.day.task).toBeUndefined();
      expect(screen.body.progress).toEqual({ done: 0, total: 3 });
      expect(screen.body.today.day.pickerChosen).toBeUndefined();
      await api().post(`/groups/${groupId}/roulette/pick-member`).set('authorization', owner).expect(201);
      const picked = (await api().get(`/screen/${token}`).expect(200)).body;
      expect(picked.today.day.pickerChosen).toBe(true);
      expect(picked.today.day.memberSpin.candidates).toHaveLength(3);
      expect(screen.body.leaders.map((l: { displayName: string }) => l.displayName).sort()).toEqual([
        'Ira',
        'Maria',
        'Oleh',
      ]);
      expect(JSON.stringify(screen.body)).not.toMatch(/"mine"|memberId|inviteTokenHash|screenSecretHash/);
    });

    it('should show the photos of the day as the room may see them', async () => {
      const { owner, groupId, token: invite } = await fixture.startedGame();
      const ira = await fixture.join(invite, 'Ira');
      expect((await fixture.submit(groupId, ira)).status).toBe(201);
      const url = (await api().post(`/groups/${groupId}/screen`).set('authorization', owner)).body.url as string;

      const screen = (
        await api()
          .get(`/screen/${url.split('/screen/')[1]}`)
          .expect(200)
      ).body;

      expect(screen.photos).toHaveLength(1);
      expect(screen.photos[0]).toMatchObject({ displayName: 'Ira', access: 'blur' });
      expect(screen.photos[0].photoUrl).toBeUndefined();
      expect(typeof screen.photos[0].blurUrl).toBe('string');
      expect(screen.photos[0].memberId).toBeUndefined();
      // The room's link opens the blurred file as the room, and reading it names nobody.
      await api().get(screen.photos[0].blurUrl).expect(200);
      expect(Buffer.from(screen.photos[0].blurUrl.replace('/p/', ''), 'base64url').toString('latin1')).not.toMatch(
        /"a":|"s":/,
      );
      expect(typeof screen.nextDayAt === 'string' || screen.nextDayAt === undefined).toBe(true);
    });

    it('should stop the old link when a new one is issued or the link is turned off', async () => {
      const { owner, groupId } = await meetingGame();
      const first = (
        (await api().post(`/groups/${groupId}/screen`).set('authorization', owner)).body.url as string
      ).split('/screen/')[1];
      const second = (
        (await api().post(`/groups/${groupId}/screen`).set('authorization', owner)).body.url as string
      ).split('/screen/')[1];
      await api().get(`/screen/${first}`).expect(404);
      await api().get(`/screen/${second}`).expect(200);
      await api().delete(`/groups/${groupId}/screen`).set('authorization', owner).expect(204);
      await api().get(`/screen/${second}`).expect(404);
      await api().get(`/screen/not-a-token`).expect(404);
    });
  });
});
