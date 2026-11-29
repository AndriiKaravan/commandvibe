import { INestApplication } from '@nestjs/common';
import { gameFixture } from './game-fixture';
import { FakeFirebase, createTestApp } from './test-app';

describe('Personal links', () => {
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
  const tokenOf = (url: string) => url.split('/j/')[1];
  const join = (token: string, displayName = 'Anyone') =>
    api()
      .post('/join')
      .send({ token, displayName, consent: { version: 'v1' } });

  it('should let only the organizer make links, one per valid name', async () => {
    const { owner, groupId, token } = await fixture.startedGame();
    const ira = await fixture.join(token, 'Ira');
    await api()
      .post(`/groups/${groupId}/personal-links`)
      .set('authorization', ira.auth)
      .send({ names: ['A'] })
      .expect(403);
    await api()
      .post(`/groups/${groupId}/personal-links`)
      .set('authorization', owner)
      .send({ names: ['  '] })
      .expect(422);
    await api()
      .post(`/groups/${groupId}/personal-links`)
      .set('authorization', owner)
      .send({ names: 'Olena' })
      .expect(400);

    const made = await api()
      .post(`/groups/${groupId}/personal-links`)
      .set('authorization', owner)
      .send({ names: ['Олена', 'Ігор'] })
      .expect(201);

    expect(made.body.items.map((i: { name: string }) => i.name)).toEqual(['Олена', 'Ігор']);
    expect(tokenOf(made.body.items[0].url)).toMatch(/^[a-f0-9]{20}_[A-Za-z0-9_-]{22}$/);
  });

  it('should join under the given name, even with the group link closed, and only once', async () => {
    const { owner, groupId } = await fixture.startedGame();
    await api().post(`/groups/${groupId}/invite/close`).set('authorization', owner).expect(204);
    const made = await api()
      .post(`/groups/${groupId}/personal-links`)
      .set('authorization', owner)
      .send({ names: ['Олена'] })
      .expect(201);
    const token = tokenOf(made.body.items[0].url);

    const preview = await api().get(`/join/${token}`).expect(200);
    expect(preview.body.personalName).toBe('Олена');

    const joined = await join(token, 'Хтось інший');
    expect(joined.status).toBe(201);
    expect(joined.body.member.displayName).toBe('Олена');
    expect(joined.body.member.status).toBe('active');

    const again = await join(token);
    expect(again.status).toBe(410);
    expect(again.body.message).toBe('personal_link_used');

    const list = await api().get(`/groups/${groupId}/personal-links`).set('authorization', owner).expect(200);
    expect(list.body.items).toEqual([{ name: 'Олена', used: true }]);
  });

  it('should refuse a made-up personal link', async () => {
    const { groupId } = await fixture.startedGame();
    expect((await join(`${groupId}_${'x'.repeat(22)}`)).status).toBe(410);
  });
});
