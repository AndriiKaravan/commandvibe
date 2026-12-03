import { INestApplication } from '@nestjs/common';
import { execFileSync } from 'node:child_process';
import { mkdtempSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join as joinPath } from 'node:path';
import { jpeg } from '../src/photos/testing/fixture-images';
import { gameFixture } from './game-fixture';
import { FakeFirebase, createTestApp } from './test-app';
import { TestSocket } from './ws-client';

const vase = 'Моя ваза 🏺';

describe('Photo caption', () => {
  let app: INestApplication;
  const firebase = new FakeFirebase();
  const clock = { now: new Date() };
  const sockets: TestSocket[] = [];
  let fixture: ReturnType<typeof gameFixture>;

  beforeAll(async () => {
    app = await createTestApp({ firebase, clock });
    fixture = gameFixture(app, firebase);
  });

  afterEach(() => {
    sockets.splice(0).forEach((socket) => socket.close());
    clock.now = new Date();
  });

  afterAll(async () => {
    await app.close();
  });

  const api = () => fixture.api();

  async function player(token: string, name: string) {
    const response = await api()
      .post('/join')
      .send({ consent: { version: 'test' }, token, displayName: name });
    return {
      auth: `Bearer ${response.body.accessToken}`,
      accessToken: response.body.accessToken as string,
      refreshToken: response.body.refreshToken as string,
      memberId: response.body.member.id as string,
    };
  }

  /** A moved clock expires access tokens. */
  async function reauth(member: { refreshToken: string }): Promise<string> {
    const response = await api().post('/auth/refresh').send({ refreshToken: member.refreshToken });
    return `Bearer ${response.body.accessToken}`;
  }

  async function game() {
    const started = await fixture.startedGame();
    const calendar = await api().get(`/groups/${started.groupId}/calendar`).set('authorization', started.owner);
    return { ...started, opensAt: new Date(calendar.body.days[0].opensAt as string) };
  }

  const afterReveal = (opensAt: Date) => new Date(opensAt.getTime() + 58 * 3600_000);

  async function upload(groupId: string, auth: string, caption?: string) {
    const call = api()
      .post(`/groups/${groupId}/days/0/submission`)
      .set('authorization', auth)
      .set('content-type', 'image/jpeg');
    if (caption !== undefined) {
      call.set('x-photo-caption', caption);
    }
    return call.send(await jpeg({ width: 800, height: 600 }));
  }

  const setCaption = (groupId: string, auth: string, body: object) =>
    api().put(`/groups/${groupId}/days/0/submission/caption`).set('authorization', auth).send(body);

  const day = (groupId: string, auth: string) =>
    api().get(`/groups/${groupId}/days/0/submissions`).set('authorization', auth);

  const itemOf = (body: { items: { memberId: string }[] }, memberId: string) =>
    body.items.find((item) => item.memberId === memberId) as { access: string; caption?: string } | undefined;

  it('should keep a caption sent with the photo, show it to the author and to whoever sees the photo in full only', async () => {
    const { groupId, token } = await game();
    const ira = await player(token, 'Ira');
    const oleh = await player(token, 'Oleh');
    const created = await upload(groupId, ira.auth, encodeURIComponent(vase));
    expect(created.status).toBe(201);
    expect(created.body.caption).toBe(vase);

    expect((await day(groupId, ira.auth)).body.mine.caption).toBe(vase);
    const blurred = itemOf((await day(groupId, oleh.auth)).body, ira.memberId);
    expect(blurred?.access).toBe('blur');
    expect(blurred).not.toHaveProperty('caption');

    expect((await upload(groupId, oleh.auth)).status).toBe(201);
    const full = itemOf((await day(groupId, oleh.auth)).body, ira.memberId);
    expect(full?.access).toBe('full');
    expect(full?.caption).toBe(vase);
    const feed = await api().get(`/groups/${groupId}/feed`).set('authorization', oleh.auth);
    expect(JSON.stringify(feed.body)).toContain(vase);
  });

  it('should refuse a caption longer than 140 characters instead of cutting it, before taking the photo', async () => {
    const { groupId, token } = await game();
    const ira = await player(token, 'Ira');
    const response = await upload(groupId, ira.auth, encodeURIComponent('а'.repeat(141)));
    expect(response.status).toBe(400);
    expect(response.body.message).toBe('caption_too_long');
    expect((await day(groupId, ira.auth)).body.mine).toBeUndefined();
  });

  it('should refuse a header that is not percent-encoded text', async () => {
    const { groupId, token } = await game();
    const ira = await player(token, 'Ira');
    const response = await upload(groupId, ira.auth, '%E0');
    expect(response.status).toBe(400);
    expect(response.body.message).toBe('invalid_caption');
  });

  it('should change the caption before the reveal and tell the group', async () => {
    const { groupId, token } = await game();
    const ira = await player(token, 'Ira');
    const oleh = await player(token, 'Oleh');
    const created = await upload(groupId, ira.auth, encodeURIComponent(vase));
    const socket = await TestSocket.connect(app, oleh.accessToken);
    sockets.push(socket);
    await socket.next((frame) => frame.t === 'ready');
    const id = socket.subscribe(`group:${groupId}`);
    await socket.next((frame) => frame.t === 'ack' && frame.id === id && Array.isArray(frame.ok));

    const changed = await setCaption(groupId, ira.auth, { caption: '  Не чашка,\nа ваза ', version: created.body.version });
    expect(changed.status).toBe(200);
    expect(changed.body.caption).toBe('Не чашка, а ваза');
    expect(changed.body.version).toBe(created.body.version);
    const event = await socket.next((frame) => frame.t === 'event' && frame.type === 'submission.caption');
    expect(event.data).toEqual({ dayIndex: 0, memberId: ira.memberId });

    const removed = await setCaption(groupId, ira.auth, { caption: '', version: created.body.version });
    expect(removed.status).toBe(200);
    expect(removed.body).not.toHaveProperty('caption');
  });

  it('should refuse a change with a stale version, on a hidden photo, after the reveal, or too long', async () => {
    const { groupId, token, owner, opensAt } = await game();
    const ira = await player(token, 'Ira');
    const oleh = await player(token, 'Oleh');
    const first = await upload(groupId, ira.auth, encodeURIComponent(vase));
    const version = first.body.version as string;

    const stale = await setCaption(groupId, ira.auth, { caption: 'x', version: 'nope' });
    expect([stale.status, stale.body.message]).toEqual([409, 'version_mismatch']);
    const long = await setCaption(groupId, ira.auth, { caption: 'а'.repeat(141), version });
    expect([long.status, long.body.message]).toEqual([400, 'caption_too_long']);
    const none = await setCaption(groupId, oleh.auth, { caption: 'x', version });
    expect([none.status, none.body.message]).toEqual([404, 'no_photo']);

    await api()
      .put(`/groups/${groupId}/days/0/submissions/${ira.memberId}/hidden`)
      .set('authorization', owner)
      .send({ hidden: true })
      .expect(204);
    const hidden = await setCaption(groupId, ira.auth, { caption: 'x', version });
    expect([hidden.status, hidden.body.message]).toEqual([409, 'photo_hidden']);

    expect((await upload(groupId, oleh.auth, encodeURIComponent('Олег'))).status).toBe(201);
    const olehVersion = (await day(groupId, oleh.auth)).body.mine.version as string;
    clock.now = afterReveal(opensAt);
    const late = await setCaption(groupId, await reauth(oleh), { caption: 'x', version: olehVersion });
    expect([late.status, late.body.message]).toEqual([409, 'reveal_passed']);
  });

  it('should keep the caption sent with a photo taken after the reveal', async () => {
    const { groupId, token, opensAt } = await game();
    const ira = await player(token, 'Ira');
    clock.now = afterReveal(opensAt);
    const late = await upload(groupId, await reauth(ira), encodeURIComponent(vase));
    expect(late.status).toBe(201);
    expect(late.body.caption).toBe(vase);
  });

  it('should keep the caption on a replacement without the header and set it with one', async () => {
    const { groupId, token } = await game();
    const ira = await player(token, 'Ira');
    const first = await upload(groupId, ira.auth, encodeURIComponent(vase));
    const replace = async (version: string, caption?: string) => {
      const call = api()
        .put(`/groups/${groupId}/days/0/submission?replaces=${version}`)
        .set('authorization', ira.auth)
        .set('content-type', 'image/jpeg');
      if (caption !== undefined) {
        call.set('x-photo-caption', caption);
      }
      return call.send(await jpeg({ width: 640, height: 480 }));
    };
    const kept = await replace(first.body.version as string);
    expect(kept.status).toBe(200);
    expect(kept.body.caption).toBe(vase);
    const cleared = await replace(kept.body.version as string, '');
    expect(cleared.status).toBe(200);
    expect(cleared.body).not.toHaveProperty('caption');
  });

  it('should put my captions, and only mine, into my data', async () => {
    const { groupId, token } = await game();
    const ira = await player(token, 'Ira');
    const oleh = await player(token, 'Oleh');
    await upload(groupId, ira.auth, encodeURIComponent(vase));
    await upload(groupId, oleh.auth, encodeURIComponent('Secret of Oleh'));
    const response = await api()
      .get(`/groups/${groupId}/me/export`)
      .set('authorization', ira.auth)
      .buffer(true)
      .parse((res, done) => {
        const chunks: Buffer[] = [];
        res.on('data', (c: Buffer) => chunks.push(c));
        res.on('end', () => done(null, Buffer.concat(chunks)));
      });
    expect(response.status).toBe(200);
    const file = joinPath(mkdtempSync(joinPath(tmpdir(), 'caption-')), 'my.zip');
    writeFileSync(file, response.body as Buffer);
    const captions = JSON.parse(execFileSync('unzip', ['-p', file, 'captions.json']).toString());
    expect(captions).toEqual([{ day: 1, text: vase }]);
  });
});
