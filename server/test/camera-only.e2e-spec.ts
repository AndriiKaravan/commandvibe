import { INestApplication } from '@nestjs/common';
import { jpeg } from '../src/photos/testing/fixture-images';
import { gameFixture } from './game-fixture';
import { FakeFirebase, createTestApp } from './test-app';

describe('Camera only', () => {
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

  const send = async (groupId: string, auth: string, source: string) =>
    fixture
      .api()
      .post(`/groups/${groupId}/days/0/submission?source=${source}`)
      .set('authorization', auth)
      .set('content-type', 'image/jpeg')
      .send(await jpeg({ width: 800, height: 600 }));
  const day = async (groupId: string, auth: string) =>
    (await fixture.api().get(`/groups/${groupId}/days/0/submissions`).set('authorization', auth)).body;

  it('should tell the app the group takes camera photos only, and mark a gallery photo for the organizer', async () => {
    const { owner, groupId, token } = await fixture.startedGame();
    const ira = await fixture.join(token, 'Ira');
    const taras = await fixture.join(token, 'Taras');
    expect((await day(groupId, ira.auth)).cameraOnly).toBe(false);
    await fixture
      .api()
      .patch(`/groups/${groupId}/settings`)
      .set('authorization', owner)
      .send({ cameraOnly: true })
      .expect(204);
    expect((await day(groupId, ira.auth)).cameraOnly).toBe(true);

    expect((await send(groupId, ira.auth, 'camera')).status).toBe(201);
    expect((await send(groupId, taras.auth, 'gallery')).status).toBe(201);
    const seen = (await day(groupId, owner)).items as { memberId: string; moderation: { offRule: boolean } }[];
    expect(seen.find((item) => item.memberId === ira.memberId)?.moderation.offRule).toBe(false);
    expect(seen.find((item) => item.memberId === taras.memberId)?.moderation.offRule).toBe(true);
  });

  it('should not mark anything while the rule is off', async () => {
    const { owner, groupId, token } = await fixture.startedGame();
    const ira = await fixture.join(token, 'Ira');
    await send(groupId, ira.auth, 'gallery');
    expect((await day(groupId, owner)).items[0].moderation.offRule).toBe(false);
  });
});
