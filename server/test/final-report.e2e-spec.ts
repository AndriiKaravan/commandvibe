import { INestApplication } from '@nestjs/common';
import sharp from 'sharp';
import { GROUPS, MEMBERS, MemberRepository } from '../src/data/repositories';
import { gameFixture } from './game-fixture';
import { FakeFirebase, createTestApp } from './test-app';

describe('Final and HR report', () => {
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

  /** Three players: Ira first and liked by Oleh, Oleh second, Maria joined but did nothing (so cannot like yet). */
  async function playedGame() {
    const { owner, groupId, token } = await fixture.startedGame();
    const ira = await fixture.join(token, 'Ira');
    const oleh = await fixture.join(token, 'Oleh');
    const maria = await fixture.join(token, 'Maria');
    expect((await fixture.submit(groupId, ira)).status).toBe(201);
    expect((await fixture.submit(groupId, oleh)).status).toBe(201);
    for (const fan of [oleh, maria]) {
      await api().put(`/groups/${groupId}/days/0/submissions/${ira.memberId}/like`).set('authorization', fan.auth);
    }
    return { owner, groupId, ira, oleh, maria };
  }

  const finish = (groupId: string) => app.get(GROUPS).update(groupId, { status: 'finished' });

  describe('final', () => {
    it('should wait for the end of the game', async () => {
      const { groupId, ira } = await playedGame();
      const early = await api().get(`/groups/${groupId}/final`).set('authorization', ira.auth);
      expect(early.status).toBe(409);
      expect(early.body.message).toBe('not_finished');
    });

    it('should name the top three, the nominations and open the prizes', async () => {
      const { owner, groupId, ira } = await playedGame();
      await api()
        .put(`/groups/${groupId}/prizes`)
        .set('authorization', owner)
        .send({ places: ['Сертифікат'], sympathy: 'Торт', showNow: false })
        .expect(200);
      await finish(groupId);

      const final = (await api().get(`/groups/${groupId}/final`).set('authorization', ira.auth).expect(200)).body;

      expect(final.top[0]).toMatchObject({ rank: 1, displayName: 'Ira' });
      expect(final.top.length).toBeLessThanOrEqual(3);
      expect(final.nominations.fastest.displayName).toBe('Ira');
      expect(final.nominations.popularPhoto).toMatchObject({ displayName: 'Ira', likes: 1, dayIndex: 0 });
      expect(final.nominations.sympathy).toMatchObject({ displayName: 'Ira', fans: 1 });
      expect(final.prizes).toMatchObject({ places: ['Сертифікат'], sympathy: 'Торт', hidden: false });
      expect(JSON.stringify(final)).not.toContain('memberId');
    });

    it('should build a collage of the photos with a watermark band', async () => {
      const { groupId, ira } = await playedGame();
      await finish(groupId);

      const collage = await api().get(`/groups/${groupId}/final/collage`).set('authorization', ira.auth).expect(200);

      expect(collage.headers['content-type']).toBe('image/jpeg');
      const meta = await sharp(collage.body as Buffer).metadata();
      expect(meta.format).toBe('jpeg');
      expect(meta.width).toBeGreaterThanOrEqual(800);
    });
  });

  describe('HR report', () => {
    it('should give the organizer only group numbers, never a person', async () => {
      const { owner, groupId, ira } = await playedGame();
      await api().get(`/groups/${groupId}/report`).set('authorization', ira.auth).expect(403);

      const report = (await api().get(`/groups/${groupId}/report`).set('authorization', owner).expect(200)).body;

      expect(report.engagement).toEqual({ joined: 3, active: 3, played: 2, playedShare: 0.67, averageShare: 0.67 });
      expect(report.days[0]).toMatchObject({ dayIndex: 0, done: 2, total: 3, likes: 1 });
      expect(report.days[0].change).toBeUndefined();
      expect(report.tasks[0]).toMatchObject({ dayIndex: 0, done: 2, likes: 1 });
      expect(typeof report.tasks[0].title).toBe('string');
      const text = JSON.stringify(report);
      for (const name of ['Ira', 'Oleh', 'Maria', 'memberId']) {
        expect(text).not.toContain(name);
      }
    });

    it('should break the game down by departments of five or more, and hide smaller ones', async () => {
      const { owner, groupId, token } = await fixture.startedGame();
      const players = [];
      for (const name of ['A1', 'A2', 'A3', 'A4', 'A5', 'B1']) {
        players.push(await fixture.join(token, name));
      }
      const members = app.get<MemberRepository>(MEMBERS);
      for (const [index, player] of players.entries()) {
        await members.update(groupId, player.memberId, { department: index < 5 ? 'Sales' : 'IT' });
      }
      await fixture.submit(groupId, players[0]);
      await fixture.submit(groupId, players[5]);

      const report = (await api().get(`/groups/${groupId}/report`).set('authorization', owner).expect(200)).body;
      expect(report.departments).toEqual({
        items: [{ name: 'Sales', active: 5, played: 1, playedShare: 0.2, averageShare: 0.2 }],
        hidden: 1,
      });
      expect(JSON.stringify(report.departments)).not.toContain('IT');
    });

    it("should compare a finished game with the organizer's previous one", async () => {
      const first = await playedGame();
      await finish(first.groupId);
      const earlier = (await api().get(`/groups/${first.groupId}/report`).set('authorization', first.owner)).body;
      expect(earlier.previous).toBeUndefined();

      const created = await api()
        .post('/groups')
        .set('authorization', first.owner)
        .send({ name: 'Spring', timezone: 'Europe/Kyiv', playsToo: false });
      const second = created.body.group.id as string;
      const kyivToday = new Intl.DateTimeFormat('en-CA', { timeZone: 'Europe/Kyiv' }).format(new Date());
      await api()
        .put(`/groups/${second}/game`)
        .set('authorization', first.owner)
        .send({ startDate: kyivToday, days: 7, openTime: '00:00', mode: 'auto', categories: ['home'] })
        .expect(200);
      await api().get(`/groups/${second}/today`).set('authorization', first.owner).expect(200);
      await finish(second);
      await app.get(GROUPS).delete(first.groupId);

      const report = (await api().get(`/groups/${second}/report`).set('authorization', first.owner)).body;
      expect(report.previous).toMatchObject({ groupName: 'Office', active: 3, playedShare: 0.67, photos: 2 });
      const csv = (await api().get(`/groups/${second}/report.csv`).set('authorization', first.owner)).text;
      expect(csv).toContain('previous_group,finished,days,active,played_share,average_share,photos');
    });

    it('should offer the same numbers as CSV', async () => {
      const { owner, groupId } = await playedGame();
      const csv = await api().get(`/groups/${groupId}/report.csv`).set('authorization', owner).expect(200);
      expect(csv.headers['content-type']).toContain('text/csv');
      expect(csv.text).toContain('day,done,total,share');
      expect(csv.text.startsWith('\uFEFF')).toBe(true);
      expect(csv.text).not.toContain('Ira');
    });
  });
});
