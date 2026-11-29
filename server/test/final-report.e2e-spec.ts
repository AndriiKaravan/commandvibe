import { execFileSync } from 'node:child_process';
import { INestApplication } from '@nestjs/common';
import sharp from 'sharp';
import { GROUPS, MEMBERS, MemberRepository } from '../src/data/repositories';
import { RetentionService } from '../src/retention/retention.service';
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

  describe('final video', () => {
    const hasFfmpeg = (() => {
      try {
        execFileSync(process.env.FFMPEG_PATH ?? 'ffmpeg', ['-version'], { stdio: 'ignore' });
        return true;
      } catch {
        return false;
      }
    })();
    const withFfmpeg = hasFfmpeg ? it : it.skip;

    withFfmpeg(
      'should render a 30–60 s video for the organizer and leave out photos their authors took out',
      async () => {
        const { owner, groupId, ira, oleh } = await playedGame();
        await api()
          .put(`/groups/${groupId}/days/0/submission/final`)
          .set('authorization', ira.auth)
          .send({ hidden: true })
          .expect(204);
        await finish(groupId);

        await api().post(`/groups/${groupId}/final/video`).set('authorization', ira.auth).expect(403);
        expect((await api().get(`/groups/${groupId}/final/video.mp4`).set('authorization', owner)).status).toBe(404);
        const made = await api().post(`/groups/${groupId}/final/video`).set('authorization', owner).expect(201);
        expect(made.body.seconds).toBeGreaterThanOrEqual(30);
        expect(made.body.seconds).toBeLessThanOrEqual(60);
        expect(made.body.photos).toBe(1);

        const file = await api()
          .get(`/groups/${groupId}/final/video.mp4`)
          .set('authorization', owner)
          .buffer(true)
          .parse((response, done) => {
            const chunks: Buffer[] = [];
            response.on('data', (chunk: Buffer) => chunks.push(chunk));
            response.on('end', () => done(null, Buffer.concat(chunks)));
          })
          .expect(200);
        expect(file.headers['content-type']).toBe('video/mp4');
        expect((file.body as Buffer).subarray(4, 8).toString()).toBe('ftyp');
        // Ira took her liked photo out of the final, so the nomination goes to the next one.
        const final = (await api().get(`/groups/${groupId}/final`).set('authorization', oleh.auth)).body;
        expect(final.nominations.popularPhoto.displayName).toBe('Oleh');
      },
      120_000,
    );

    withFfmpeg(
      'should drop the stored video when a photo in it is taken out or its author erases their data',
      async () => {
        const { owner, groupId, ira, oleh } = await playedGame();
        await finish(groupId);
        const video = () => api().get(`/groups/${groupId}/final/video.mp4`).set('authorization', owner);

        await api().post(`/groups/${groupId}/final/video`).set('authorization', owner).expect(201);
        expect((await video()).status).toBe(200);
        await api()
          .put(`/groups/${groupId}/days/0/submission/final`)
          .set('authorization', oleh.auth)
          .send({ hidden: true })
          .expect(204);
        expect((await video()).status).toBe(404);

        await api().post(`/groups/${groupId}/final/video`).set('authorization', owner).expect(201);
        await api().delete(`/groups/${groupId}/me`).set('authorization', ira.auth).expect(204);
        expect((await video()).status).toBe(404);
      },
      120_000,
    );

    it('should let only the author take a photo out of the final, and refuse before the game ends', async () => {
      const { groupId, ira, oleh, owner } = await playedGame();
      const path = `/groups/${groupId}/days/0/submission/final`;
      expect((await api().put(path).set('authorization', oleh.auth).send({ hidden: 'yes' })).status).toBe(400);
      await api().put(path).set('authorization', ira.auth).send({ hidden: false }).expect(204);
      expect(
        (
          await api()
            .put(`/groups/${groupId}/days/3/submission/final`)
            .set('authorization', ira.auth)
            .send({ hidden: true })
        ).status,
      ).toBe(404);
      expect((await api().post(`/groups/${groupId}/final/video`).set('authorization', owner)).body.message).toBe(
        'not_finished',
      );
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
      // Listing Sales would leave 6 − 5 = one IT person whose result anyone could subtract.
      expect(report.departments).toEqual({ items: [], hidden: 2 });
      expect(JSON.stringify(report.departments)).not.toContain('IT');
    });

    it('should never leave fewer than five people outside the listed departments', async () => {
      const { owner, groupId, token } = await fixture.startedGame();
      const names = ['A1', 'A2', 'A3', 'A4', 'A5', 'B1', 'B2', 'B3', 'B4', 'B5', 'B6', 'C1'];
      const players = [];
      for (const name of names) {
        players.push(await fixture.join(token, name));
      }
      const members = app.get<MemberRepository>(MEMBERS);
      for (const [index, player] of players.entries()) {
        await members.update(groupId, player.memberId, { department: index < 5 ? 'Sales' : index < 11 ? 'Ops' : 'IT' });
      }
      await fixture.submit(groupId, players[11]);

      const report = (await api().get(`/groups/${groupId}/report`).set('authorization', owner).expect(200)).body;
      const listed = report.departments.items.reduce((sum: number, line: { active: number }) => sum + line.active, 0);
      expect(report.engagement.active - listed).toBeGreaterThanOrEqual(5);
      expect(report.departments.items.map((line: { name: string }) => line.name)).toEqual(['Ops']);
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

    it("should name the tasks in the group's language", async () => {
      const { owner, groupId } = await playedGame();
      await api().patch(`/groups/${groupId}/settings`).set('authorization', owner).send({ language: 'en' }).expect(204);
      const report = (await api().get(`/groups/${groupId}/report`).set('authorization', owner)).body;
      expect(report.tasks[0].title).not.toMatch(/[а-яіїєґ]/i);
    });

    it('should keep the numbers of a game whose report nobody opened before it was erased', async () => {
      const first = await playedGame();
      await finish(first.groupId);
      await app.get(RetentionService).purge(first.groupId);

      const created = await api()
        .post('/groups')
        .set('authorization', first.owner)
        .send({ name: 'Spring', timezone: 'Europe/Kyiv', playsToo: false });
      const second = created.body.group.id as string;
      await finish(second);
      const report = (await api().get(`/groups/${second}/report`).set('authorization', first.owner)).body;
      expect(report.previous).toMatchObject({ groupName: 'Office', active: 3, photos: 2 });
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
