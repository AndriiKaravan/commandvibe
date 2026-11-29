import { INestApplication } from '@nestjs/common';
import { GROUPS, NOTIFICATIONS, NotificationRepository } from '../src/data/repositories';
import { gameFixture } from './game-fixture';
import { FakeFirebase, createTestApp } from './test-app';

describe('Prizes and nudges', () => {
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

  describe('prizes', () => {
    const prizes = { places: ['🏆 Сертифікат', 'Квиток у кіно', ''], fastest: 'Кава', popular: '', sympathy: 'Торт' };

    it('should let only the organizer name the prizes, within limits', async () => {
      const { owner, groupId, token } = await fixture.startedGame();
      const member = await fixture.join(token, 'Ira');
      await api()
        .put(`/groups/${groupId}/prizes`)
        .set('authorization', member.auth)
        .send({ ...prizes, showNow: true })
        .expect(403);
      await api()
        .put(`/groups/${groupId}/prizes`)
        .set('authorization', owner)
        .send({ places: ['x'.repeat(61)], showNow: true })
        .expect(400);
      await api().put(`/groups/${groupId}/prizes`).set('authorization', owner).send({ places: 'one' }).expect(400);
      const saved = await api()
        .put(`/groups/${groupId}/prizes`)
        .set('authorization', owner)
        .send({ ...prizes, showNow: true });
      expect(saved.status).toBe(200);
      expect(saved.body).toEqual({
        showNow: true,
        hidden: false,
        places: ['🏆 Сертифікат', 'Квиток у кіно'],
        fastest: 'Кава',
        sympathy: 'Торт',
      });
    });

    it('should keep each prize at its place when an earlier place is left blank', async () => {
      const { owner, groupId } = await fixture.startedGame();
      const saved = await api()
        .put(`/groups/${groupId}/prizes`)
        .set('authorization', owner)
        .send({ places: ['', 'Піца', '  '], showNow: true })
        .expect(200);
      expect(saved.body.places).toEqual(['', 'Піца']);
    });

    it('should show members the prizes at once only when the organizer wants it', async () => {
      const { owner, groupId, token } = await fixture.startedGame();
      const member = await fixture.join(token, 'Ira');
      await api()
        .put(`/groups/${groupId}/prizes`)
        .set('authorization', owner)
        .send({ ...prizes, showNow: false })
        .expect(200);

      const surprise = await api().get(`/groups/${groupId}/prizes`).set('authorization', member.auth).expect(200);
      expect(surprise.body).toEqual({ showNow: false, hidden: true });
      // The group itself must not carry them either.
      const group = await api().get(`/groups/${groupId}`).set('authorization', member.auth).expect(200);
      expect(group.body.prizes).toBeUndefined();
      expect(JSON.stringify(group.body)).not.toContain('Сертифікат');
      expect(group.body.screenSecretHash).toBeUndefined();
      const own = await api().get(`/groups/${groupId}/prizes`).set('authorization', owner).expect(200);
      expect(own.body.places).toEqual(['🏆 Сертифікат', 'Квиток у кіно']);

      await app.get(GROUPS).update(groupId, { status: 'finished' });
      const final = await api().get(`/groups/${groupId}/prizes`).set('authorization', member.auth).expect(200);
      expect(final.body.hidden).toBe(false);
      expect(final.body.places[0]).toBe('🏆 Сертифікат');
    });

    it('should answer an empty list before the organizer names any', async () => {
      const { groupId, token } = await fixture.startedGame();
      const member = await fixture.join(token, 'Ira');
      const shown = await api().get(`/groups/${groupId}/prizes`).set('authorization', member.auth).expect(200);
      expect(shown.body).toEqual({ showNow: false, hidden: false, places: [] });
    });
  });

  describe('nudges', () => {
    const bell = (groupId: string, memberId: string) =>
      app.get<NotificationRepository>(NOTIFICATIONS).list(groupId, memberId, 50);

    it('should nudge, anonymously, only those who have not done today', async () => {
      const { groupId, token } = await fixture.startedGame();
      const ira = await fixture.join(token, 'Ira');
      const oleh = await fixture.join(token, 'Oleh');
      const maria = await fixture.join(token, 'Maria');
      expect((await fixture.submit(groupId, maria)).status).toBe(201);

      const sent = await api().post(`/groups/${groupId}/nudge`).set('authorization', ira.auth);

      expect(sent.status).toBe(201);
      expect(sent.body).toEqual({ nudged: 1 });
      const nudge = (await bell(groupId, oleh.memberId)).find((n) => n.kind === 'nudge');
      expect(nudge).toBeDefined();
      expect(nudge?.actorMemberId).toBeUndefined();
      expect((await bell(groupId, maria.memberId)).some((n) => n.kind === 'nudge')).toBe(false);
      expect((await bell(groupId, ira.memberId)).some((n) => n.kind === 'nudge')).toBe(false);
    });

    it('should let each person nudge once a day and reach each person once a day', async () => {
      const { groupId, token } = await fixture.startedGame();
      const ira = await fixture.join(token, 'Ira');
      const oleh = await fixture.join(token, 'Oleh');
      const taras = await fixture.join(token, 'Taras');

      await api().post(`/groups/${groupId}/nudge`).set('authorization', ira.auth).expect(201);
      const again = await api().post(`/groups/${groupId}/nudge`).set('authorization', ira.auth);
      expect(again.status).toBe(409);
      expect(again.body.message).toBe('nudge_used');
      await api().post(`/groups/${groupId}/nudge`).set('authorization', taras.auth).expect(201);

      expect((await bell(groupId, oleh.memberId)).filter((n) => n.kind === 'nudge')).toHaveLength(1);
      const progress = await api().get(`/groups/${groupId}/progress`).set('authorization', ira.auth).expect(200);
      expect(progress.body.nudgedToday).toBe(true);
    });

    it('should refuse an organizer who does not play', async () => {
      const { owner, groupId } = await fixture.startedGame();
      await api().post(`/groups/${groupId}/nudge`).set('authorization', owner).expect(403);
    });
  });
});
