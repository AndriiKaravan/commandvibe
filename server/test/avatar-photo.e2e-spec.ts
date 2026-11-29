import { INestApplication } from '@nestjs/common';
import sharp from 'sharp';
import { MEMBERS } from '../src/data/repositories';
import { jpeg } from '../src/photos/testing/fixture-images';
import { gameFixture } from './game-fixture';
import { FakeFirebase, createTestApp } from './test-app';

describe('Own photo as avatar', () => {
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
  const upload = async (groupId: string, auth: string, body: Buffer, type = 'image/jpeg') =>
    api().put(`/groups/${groupId}/me/avatar-photo`).set('authorization', auth).set('content-type', type).send(body);
  const binary = (path: string) =>
    api()
      .get(path)
      .buffer(true)
      .parse((res, done) => {
        const chunks: Buffer[] = [];
        res.on('data', (c: Buffer) => chunks.push(c));
        res.on('end', () => done(null, Buffer.concat(chunks)));
      });

  it('should keep a small square copy of the photo and show it to the group', async () => {
    const { groupId, token } = await fixture.startedGame();
    const ira = await fixture.join(token, 'Ira');

    const response = await upload(groupId, ira.auth, await jpeg({ width: 1200, height: 800 }));

    expect(response.status).toBe(200);
    const avatar = response.body.avatar as string;
    expect(avatar).toMatch(/^photo:\/avatars\/[a-f0-9]+\/[a-f0-9]+\/[A-Za-z0-9_-]{22}\.jpg$/);
    const image = await binary(avatar.slice('photo:'.length));
    expect(image.status).toBe(200);
    const meta = await sharp(image.body as Buffer).metadata();
    expect([meta.width, meta.height]).toEqual([256, 256]);
    expect(meta.exif).toBeUndefined();
    const members = await api().get(`/groups/${groupId}/members`).set('authorization', ira.auth).expect(200);
    expect(JSON.stringify(members.body)).toContain(avatar);
  });

  it('should refuse something that is not an image', async () => {
    const { groupId, token } = await fixture.startedGame();
    const ira = await fixture.join(token, 'Ira');
    expect((await upload(groupId, ira.auth, Buffer.from('not an image'))).status).toBe(422);
  });

  it('should let the organizer take an unsuitable photo down, and the old link stops working', async () => {
    const { owner, groupId, token } = await fixture.startedGame();
    const ira = await fixture.join(token, 'Ira');
    const avatar = (await upload(groupId, ira.auth, await jpeg({ width: 600, height: 600 }))).body.avatar as string;
    await api()
      .post(`/groups/${groupId}/members/${ira.memberId}/avatar/reset`)
      .set('authorization', ira.auth)
      .expect(403);

    await api().post(`/groups/${groupId}/members/${ira.memberId}/avatar/reset`).set('authorization', owner).expect(204);

    expect((await app.get(MEMBERS).get(groupId, ira.memberId))!.avatar).toBeUndefined();
    expect((await binary(avatar.slice('photo:'.length))).status).toBe(404);
  });

  it('should not let anyone set a photo avatar by hand', async () => {
    const { groupId, token } = await fixture.startedGame();
    const ira = await fixture.join(token, 'Ira');
    await api()
      .put(`/groups/${groupId}/me/avatar`)
      .set('authorization', ira.auth)
      .send({ avatar: 'photo:/avatars/x/y/z.jpg' })
      .expect(400);
  });
});
