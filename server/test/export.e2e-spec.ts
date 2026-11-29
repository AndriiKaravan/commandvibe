import { INestApplication } from '@nestjs/common';
import { execFileSync } from 'node:child_process';
import { mkdtempSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { gameFixture } from './game-fixture';
import { FakeFirebase, createTestApp } from './test-app';

describe('My data as a ZIP', () => {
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

  const unzip = (bytes: Buffer, ...args: string[]) => {
    const file = join(mkdtempSync(join(tmpdir(), 'export-')), 'my.zip');
    writeFileSync(file, bytes);
    return execFileSync('unzip', [...args, file]).toString();
  };

  it('should pack my profile, my photos, my comments and my points, and nothing of others', async () => {
    const { groupId, token } = await fixture.startedGame();
    const ira = await fixture.join(token, 'Ira');
    const oleh = await fixture.join(token, 'Oleh');
    expect((await fixture.submit(groupId, ira)).status).toBe(201);
    expect((await fixture.submit(groupId, oleh)).status).toBe(201);
    await fixture
      .api()
      .post(`/groups/${groupId}/days/0/submissions/${oleh.memberId}/comments`)
      .set('authorization', ira.auth)
      .send({ text: 'Чудово!' })
      .expect(201);
    await fixture
      .api()
      .post(`/groups/${groupId}/days/0/submissions/${ira.memberId}/comments`)
      .set('authorization', oleh.auth)
      .send({ text: 'Secret of Oleh' })
      .expect(201);

    const response = await fixture
      .api()
      .get(`/groups/${groupId}/me/export`)
      .set('authorization', ira.auth)
      .buffer(true)
      .parse((res, done) => {
        const chunks: Buffer[] = [];
        res.on('data', (c: Buffer) => chunks.push(c));
        res.on('end', () => done(null, Buffer.concat(chunks)));
      });

    expect(response.status).toBe(200);
    expect(response.headers['content-type']).toBe('application/zip');
    const bytes = response.body as Buffer;
    const listing = unzip(bytes, '-l');
    expect(listing).toContain('profile.json');
    expect(listing).toContain('points.json');
    expect(listing).toContain('comments.json');
    expect(listing).toMatch(/photos\/day-01\.jpg/);
    const profile = JSON.parse(execFileSync('unzip', ['-p', writeTemp(bytes), 'profile.json']).toString());
    expect(profile.displayName).toBe('Ira');
    const comments = execFileSync('unzip', ['-p', writeTemp(bytes), 'comments.json']).toString();
    expect(comments).toContain('Чудово!');
    expect(comments).not.toContain('Secret of Oleh');
  });

  it('should refuse an organizer who does not play', async () => {
    const { owner, groupId } = await fixture.startedGame();
    await fixture.api().get(`/groups/${groupId}/me/export`).set('authorization', owner).expect(403);
  });
});

function writeTemp(bytes: Buffer): string {
  const file = join(mkdtempSync(join(tmpdir(), 'export-')), 'my.zip');
  writeFileSync(file, bytes);
  return file;
}
