import { INestApplication } from '@nestjs/common';
import {
  GROUPS,
  MEMBERS,
  MemberRepository,
  NOTIFICATIONS,
  NotificationRepository,
  SUBMISSIONS,
} from '../src/data/repositories';
import { RetentionService } from '../src/retention/retention.service';
import { gameFixture } from './game-fixture';
import { FakeFirebase, createTestApp } from './test-app';

const tomorrow = () => {
  const today = new Intl.DateTimeFormat('en-CA', { timeZone: 'Europe/Kyiv' }).format(new Date());
  return new Date(Date.parse(`${today}T12:00:00Z`) + 24 * 3600 * 1000).toISOString().slice(0, 10);
};

describe('New game with the same team', () => {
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

  async function finishedGame() {
    const { owner, groupId, token } = await fixture.startedGame({ mode: 'vote' });
    for (const setting of [{ cameraOnly: true }, { likesCountOnly: true }]) {
      await api().patch(`/groups/${groupId}/settings`).set('authorization', owner).send(setting).expect(204);
    }
    const ira = await fixture.join(token, 'Ira');
    const oleh = await fixture.join(token, 'Oleh');
    const gone = await fixture.join(token, 'Gone');
    await api().put(`/groups/${groupId}/me/avatar`).set('authorization', ira.auth).send({ avatar: 'av03' });
    await api().post(`/groups/${groupId}/members/${gone.memberId}/remove`).set('authorization', owner).expect(204);
    await fixture.submit(groupId, ira);
    await app.get(GROUPS).update(groupId, { status: 'finished' });
    return { owner, groupId, ira, oleh, gone };
  }

  const repeat = (groupId: string, auth: string, body: object = { startDate: tomorrow() }) =>
    api().post(`/groups/${groupId}/repeat`).set('authorization', auth).send(body);

  const joinNext = (groupId: string, auth: string, consent: object | null = { version: 'test' }) =>
    api().post(`/groups/${groupId}/next-game/join`).set('authorization', auth).send({ consent });

  it('should wait for the final and be the organizer’s alone', async () => {
    const { owner, groupId, token } = await fixture.startedGame();
    const ira = await fixture.join(token, 'Ira');
    const early = await repeat(groupId, owner);
    expect(early.status).toBe(409);
    expect(early.body.message).toBe('not_finished');
    await app.get(GROUPS).update(groupId, { status: 'finished' });
    expect((await repeat(groupId, ira.auth)).status).toBe(403);
  });

  it('should start a fresh group with the same settings, mode and pack, and nothing of the old game', async () => {
    const { owner, groupId } = await finishedGame();
    const old = await app.get(GROUPS).get(groupId);

    const made = await repeat(groupId, owner).expect(201);

    const newId = made.body.group.id as string;
    expect(newId).not.toBe(groupId);
    expect(made.body.inviteUrl).toMatch(/\/j\//);
    const fresh = (await app.get(GROUPS).get(newId))!;
    expect(fresh).toMatchObject({ name: 'Office', timezone: 'Europe/Kyiv', status: 'draft', ownerUid: old!.ownerUid });
    expect(fresh.settings).toMatchObject({ cameraOnly: true, likesCountOnly: true });
    expect(fresh.game).toMatchObject({ startDate: tomorrow(), days: 7, mode: 'vote', categories: ['home'] });
    expect(await app.get<MemberRepository>(MEMBERS).list(newId)).toEqual([]);
    expect(await app.get(SUBMISSIONS).listByGroup(newId, 31)).toEqual([]);

    const after = (await app.get(GROUPS).get(groupId))!;
    expect(after.status).toBe('finished');
    expect(after.nextGame).toEqual({ groupId: newId, name: 'Office' });
    const preview = await api()
      .get(`/join/${(made.body.inviteUrl as string).split('/j/')[1]}`)
      .expect(200);
    expect(preview.body.groupName).toBe('Office');
  });

  it('should take a new name and refuse a start in the past without making a group', async () => {
    const { owner, groupId } = await finishedGame();
    const before = (await api().get('/groups').set('authorization', owner)).body.items.length;

    const past = await repeat(groupId, owner, { startDate: '2020-01-01' });
    expect(past.status).toBe(422);
    expect(past.body.message).toBe('start_in_past');
    expect((await api().get('/groups').set('authorization', owner)).body.items).toHaveLength(before);

    const named = await repeat(groupId, owner, { startDate: tomorrow(), name: '  Spring  ' }).expect(201);
    expect(named.body.group.name).toBe('Spring');
  });

  it('should tell the active players of the old group, not the removed ones', async () => {
    const { owner, groupId, ira, oleh, gone } = await finishedGame();
    await repeat(groupId, owner).expect(201);

    const bells = app.get<NotificationRepository>(NOTIFICATIONS);
    for (const player of [ira, oleh]) {
      expect((await bells.list(groupId, player.memberId, 20)).map((n) => n.kind)).toContain('new_game');
    }
    expect((await bells.list(groupId, gone.memberId, 20)).map((n) => n.kind)).not.toContain('new_game');
  });

  it('should let a player join in one tap with their own name and avatar, never someone else’s data', async () => {
    const { owner, groupId, ira, gone } = await finishedGame();
    expect((await joinNext(groupId, ira.auth)).status).toBe(404);
    const made = await repeat(groupId, owner).expect(201);
    const newId = made.body.group.id as string;

    const unconsented = await joinNext(groupId, ira.auth, null);
    expect([unconsented.status, unconsented.body.message]).toEqual([422, 'consent_required']);
    // Removal ends the member's sessions, so the old token no longer even signs in.
    expect((await joinNext(groupId, gone.auth)).status).toBe(401);
    expect((await joinNext(groupId, owner)).status).toBe(403);

    const joined = await joinNext(groupId, ira.auth).expect(201);
    expect(joined.body.member).toMatchObject({ groupId: newId, displayName: 'Ira', avatar: 'av03', status: 'active' });
    expect(joined.body.accessToken).toEqual(expect.any(String));
    const members = await app.get<MemberRepository>(MEMBERS).list(newId);
    expect(members.map((m) => m.displayName)).toEqual(['Ira']);
    expect(members[0].consent?.version).toBe('test');

    const me = await api().get(`/groups/${newId}`).set('authorization', `Bearer ${joined.body.accessToken}`);
    expect(me.status).toBe(200);
    expect((await joinNext(groupId, ira.auth)).status).toBe(409);
  });

  it('should not start a second next game while the first one lives', async () => {
    const { owner, groupId } = await finishedGame();
    const first = await repeat(groupId, owner).expect(201);
    const again = await repeat(groupId, owner);
    expect([again.status, again.body.message]).toEqual([409, 'already_repeated']);
    expect((await app.get(GROUPS).get(groupId))!.nextGame?.groupId).toBe(first.body.group.id);
  });

  it('should forget a next game that was erased, so players are not sent to nothing', async () => {
    const { owner, groupId, ira } = await finishedGame();
    const made = await repeat(groupId, owner).expect(201);
    await app.get(RetentionService).purge(made.body.group.id);

    const seen = await api().get(`/groups/${groupId}`).set('authorization', ira.auth).expect(200);
    expect(seen.body.nextGame).toBeUndefined();
    await repeat(groupId, owner).expect(201);
  });
});
