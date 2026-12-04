import { INestApplication } from '@nestjs/common';
import request from 'supertest';
import { MEMBERS, MemberRepository } from '../src/data/repositories';
import { jpeg } from '../src/photos/testing/fixture-images';
import { FakeFirebase, createTestApp } from './test-app';

const kyivToday = new Intl.DateTimeFormat('en-CA', { timeZone: 'Europe/Kyiv' }).format(new Date());

describe('Comment reports and blocking', () => {
  let app: INestApplication;
  const firebase = new FakeFirebase();

  beforeAll(async () => {
    app = await createTestApp({ firebase });
  });

  afterAll(async () => {
    await app.close();
  });

  const api = () => request(app.getHttpServer());

  async function world() {
    const uid = `org-${Math.random().toString(36).slice(2)}`;
    firebase.users.set(uid, { uid, email: `${uid}@example.com`, name: 'Owner', provider: 'google.com' });
    const signIn = await api().post('/auth/organizer').send({ idToken: uid });
    const owner = `Bearer ${signIn.body.accessToken}`;
    const created = await api()
      .post('/groups')
      .set('authorization', owner)
      .send({ name: 'Office', timezone: 'Europe/Kyiv', playsToo: false });
    const groupId = created.body.group.id as string;
    const token = (created.body.inviteUrl as string).split('/j/')[1];
    await api()
      .put(`/groups/${groupId}/game`)
      .set('authorization', owner)
      .send({ startDate: kyivToday, days: 7, openTime: '00:00', mode: 'auto', categories: ['home'] })
      .expect(200);
    await api().get(`/groups/${groupId}/today`).set('authorization', owner).expect(200);
    const join = async (name: string) => {
      const response = await api()
        .post('/join')
        .send({ consent: { version: 'test' }, token, displayName: name });
      return { auth: `Bearer ${response.body.accessToken}`, memberId: response.body.member.id as string };
    };
    const ira = await join('Ira');
    const taro = await join('Taras');
    for (const who of [ira, taro]) {
      await api()
        .post(`/groups/${groupId}/days/0/submission`)
        .set('authorization', who.auth)
        .set('content-type', 'image/jpeg')
        .send(await jpeg({ width: 800, height: 600 }))
        .expect(201);
    }
    return { groupId, owner, ira, taro };
  }

  const commentsUrl = (groupId: string, photoAuthor: string) =>
    `/groups/${groupId}/days/0/submissions/${photoAuthor}/comments`;

  const comment = async (groupId: string, auth: string, photoAuthor: string, text: string) =>
    (await api().post(commentsUrl(groupId, photoAuthor)).set('authorization', auth).send({ text }).expect(201)).body
      .id as string;

  const report = (groupId: string, auth: string, photoAuthor: string, commentId: string, body: object = {}) =>
    api().post(`${commentsUrl(groupId, photoAuthor)}/${commentId}/complaints`).set('authorization', auth).send(body);

  const queue = async (groupId: string, owner: string) =>
    (await api().get(`/groups/${groupId}/complaints`).set('authorization', owner).expect(200)).body;

  describe('comment reports', () => {
    it('should put a reported comment in the owner queue apart from photo complaints', async () => {
      const { groupId, owner, ira, taro } = await world();
      const commentId = await comment(groupId, ira.auth, taro.memberId, 'rude words');
      expect((await report(groupId, taro.auth, taro.memberId, commentId, { reason: 'inappropriate' })).status).toBe(
        204,
      );
      expect((await report(groupId, taro.auth, taro.memberId, commentId, { reason: 'other' })).status).toBe(204);

      const body = await queue(groupId, owner);
      expect(body.items).toEqual([]);
      expect(body.comments).toEqual([
        expect.objectContaining({
          commentId,
          dayIndex: 0,
          photoAuthorId: taro.memberId,
          memberId: ira.memberId,
          displayName: 'Ira',
          text: 'rude words',
          reasons: { inappropriate: 1, not_task: 0, other: 0 },
          reporters: [{ memberId: taro.memberId, displayName: 'Taras' }],
        }),
      ]);
    });

    it('should refuse reporting your own comment, an unknown one and a bad reason', async () => {
      const { groupId, ira, taro } = await world();
      const commentId = await comment(groupId, ira.auth, taro.memberId, 'hello');
      expect((await report(groupId, ira.auth, taro.memberId, commentId)).status).toBe(422);
      expect((await report(groupId, taro.auth, taro.memberId, 'f'.repeat(20))).status).toBe(404);
      expect((await report(groupId, taro.auth, taro.memberId, commentId, { reason: 'boring' })).status).toBe(422);
    });

    it('should close the report when the owner deletes the comment or dismisses the report', async () => {
      const { groupId, owner, ira, taro } = await world();
      const first = await comment(groupId, ira.auth, taro.memberId, 'one');
      const second = await comment(groupId, ira.auth, taro.memberId, 'two');
      await report(groupId, taro.auth, taro.memberId, first).expect(204);
      await report(groupId, taro.auth, taro.memberId, second).expect(204);

      await api().delete(`${commentsUrl(groupId, taro.memberId)}/${first}`).set('authorization', owner).expect(204);
      await api()
        .post(`/groups/${groupId}/comments/${second}/complaints/dismiss`)
        .set('authorization', owner)
        .expect(204);
      expect((await queue(groupId, owner)).comments).toEqual([]);
      expect(
        (await api().post(`/groups/${groupId}/comments/${second}/complaints/dismiss`).set('authorization', taro.auth))
          .status,
      ).toBe(403);
    });
  });

  describe('blocking', () => {
    const block = (groupId: string, auth: string, memberId: string) =>
      api().put(`/groups/${groupId}/blocks/${memberId}`).set('authorization', auth).send({});

    it('should hide the blocked member photos and comments from the blocker only', async () => {
      const { groupId, ira, taro } = await world();
      await comment(groupId, ira.auth, ira.memberId, 'from ira');
      await comment(groupId, taro.auth, ira.memberId, 'from taras');
      await block(groupId, taro.auth, ira.memberId).expect(204);

      const feed = await api().get(`/groups/${groupId}/feed`).set('authorization', taro.auth).expect(200);
      expect(feed.body.items.map((i: { memberId: string }) => i.memberId)).toEqual([taro.memberId]);
      const day = await api().get(`/groups/${groupId}/days/0/submissions`).set('authorization', taro.auth).expect(200);
      expect(day.body.items).toEqual([]);

      const irasFeed = await api().get(`/groups/${groupId}/feed`).set('authorization', ira.auth).expect(200);
      expect(irasFeed.body.items).toHaveLength(2);
      const irasComments = await api().get(commentsUrl(groupId, ira.memberId)).set('authorization', ira.auth);
      expect(irasComments.body.items.map((i: { text: string }) => i.text)).toEqual(['from ira', 'from taras']);
    });

    it('should hide the blocked member comments under other photos too', async () => {
      const { groupId, ira, taro } = await world();
      await comment(groupId, ira.auth, taro.memberId, 'from ira');
      await block(groupId, taro.auth, ira.memberId).expect(204);
      const items = (await api().get(commentsUrl(groupId, taro.memberId)).set('authorization', taro.auth)).body.items;
      expect(items).toEqual([]);
    });

    it('should not count the blocked member comments for the blocker', async () => {
      const { groupId, ira, taro } = await world();
      await comment(groupId, ira.auth, taro.memberId, 'from ira');
      await block(groupId, taro.auth, ira.memberId).expect(204);
      const count = async (auth: string) =>
        (await api().get(`/groups/${groupId}/feed`).set('authorization', auth)).body.items.find(
          (i: { memberId: string }) => i.memberId === taro.memberId,
        ).commentCount;
      expect(await count(taro.auth)).toBe(0);
      expect(await count(ira.auth)).toBe(1);
      const day = await api().get(`/groups/${groupId}/days/0/submissions`).set('authorization', taro.auth);
      expect(day.body.mine.commentCount).toBe(0);
    });

    it('should list my blocks, undo one and show the content again', async () => {
      const { groupId, ira, taro } = await world();
      await block(groupId, taro.auth, ira.memberId).expect(204);
      await block(groupId, taro.auth, ira.memberId).expect(204);
      const mine = await api().get(`/groups/${groupId}/blocks`).set('authorization', taro.auth).expect(200);
      expect(mine.body).toEqual({ memberIds: [ira.memberId] });
      expect((await api().get(`/groups/${groupId}/blocks`).set('authorization', ira.auth)).body).toEqual({
        memberIds: [],
      });

      await api().delete(`/groups/${groupId}/blocks/${ira.memberId}`).set('authorization', taro.auth).expect(204);
      expect((await api().get(`/groups/${groupId}/blocks`).set('authorization', taro.auth)).body.memberIds).toEqual(
        [],
      );
      const feed = await api().get(`/groups/${groupId}/feed`).set('authorization', taro.auth).expect(200);
      expect(feed.body.items).toHaveLength(2);
    });

    it('should tell the owner who blocked whom, once, and let the owner dismiss it', async () => {
      const { groupId, owner, ira, taro } = await world();
      await block(groupId, taro.auth, ira.memberId).expect(204);
      await block(groupId, taro.auth, ira.memberId).expect(204);
      const body = await queue(groupId, owner);
      expect(body.members).toEqual([
        expect.objectContaining({
          memberId: ira.memberId,
          displayName: 'Ira',
          reporters: [{ memberId: taro.memberId, displayName: 'Taras' }],
        }),
      ]);
      await api().post(`/groups/${groupId}/members/${ira.memberId}/blocks/dismiss`).set('authorization', owner).expect(204);
      expect((await queue(groupId, owner)).members).toEqual([]);
      await block(groupId, taro.auth, ira.memberId).expect(204);
      expect((await queue(groupId, owner)).members).toEqual([]);
    });

    it('should tell the owner again when a member blocks someone after the report was dismissed', async () => {
      const { groupId, owner, ira, taro } = await world();
      const complaints = async () =>
        (await api().get(`/groups/${groupId}/notifications`).set('authorization', owner)).body.items.filter(
          (i: { kind: string }) => i.kind === 'complaint',
        ).length;
      await block(groupId, taro.auth, ira.memberId).expect(204);
      await api().post(`/groups/${groupId}/members/${ira.memberId}/blocks/dismiss`).set('authorization', owner).expect(204);
      await api().delete(`/groups/${groupId}/blocks/${ira.memberId}`).set('authorization', taro.auth).expect(204);
      const before = await complaints();
      await block(groupId, taro.auth, ira.memberId).expect(204);
      expect((await queue(groupId, owner)).members).toHaveLength(1);
      expect(await complaints()).toBe(before + 1);
    });

    it('should refuse blocking yourself, an unknown member and blocking by the owner who does not play', async () => {
      const { groupId, owner, ira } = await world();
      expect((await block(groupId, ira.auth, ira.memberId)).status).toBe(422);
      expect((await block(groupId, ira.auth, 'a'.repeat(20))).status).toBe(404);
      expect((await block(groupId, owner, ira.memberId)).status).toBe(403);
    });

    it('should forget the reports of a member who deleted their data', async () => {
      const { groupId, owner, ira, taro } = await world();
      const commentId = await comment(groupId, ira.auth, taro.memberId, 'bye');
      await report(groupId, taro.auth, taro.memberId, commentId).expect(204);
      await block(groupId, taro.auth, ira.memberId).expect(204);
      await api().delete(`/groups/${groupId}/me`).set('authorization', ira.auth).expect(204);
      const body = await queue(groupId, owner);
      expect(body.comments).toEqual([]);
      expect(body.members).toEqual([]);
    });

    it('should forget whom a member blocked once they delete their data', async () => {
      const { groupId, ira, taro } = await world();
      await block(groupId, taro.auth, ira.memberId).expect(204);
      await api().delete(`/groups/${groupId}/me`).set('authorization', taro.auth).expect(204);
      const stored = await app.get<MemberRepository>(MEMBERS).get(groupId, taro.memberId);
      expect(stored?.blockedMemberIds ?? []).toEqual([]);
    });
  });
});
