import { INestApplication } from '@nestjs/common';
import {
  GROUPS,
  MEMBERS,
  MemberRepository,
  NOTIFICATIONS,
  NotificationRepository,
  SANTA,
  SantaRepository,
} from '../src/data/repositories';
import { organizerKey } from '../src/notifications/notification-kinds';
import { SantaService } from '../src/santa/santa.service';
import { Player, gameFixture } from './game-fixture';
import { FakeFirebase, createTestApp } from './test-app';

const later = () => new Date(Date.now() + 7 * 24 * 3600 * 1000).toISOString();

describe('Secret Santa', () => {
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

  async function santaGroup(players: string[]) {
    const { owner, groupId, token } = await fixture.startedGame();
    await api()
      .put(`/groups/${groupId}/santa`)
      .set('authorization', owner)
      .send({ drawAt: later(), budget: 'до 500 грн', exchangeDate: '2027-12-24' })
      .expect(200);
    const joined: Player[] = [];
    for (const name of players) {
      joined.push(await fixture.join(token, name));
    }
    return { owner, groupId, players: joined };
  }

  const view = async (groupId: string, auth: string) =>
    (await api().get(`/groups/${groupId}/santa`).set('authorization', auth).expect(200)).body;

  const optIn = (groupId: string, player: Player, wishlist = 'книжки, чай') =>
    api().put(`/groups/${groupId}/santa/me`).set('authorization', player.auth).send({ wishlist });

  it('should show a group without Santa as switched off', async () => {
    const { owner, groupId } = await fixture.startedGame();
    expect(await view(groupId, owner)).toEqual({ enabled: false });
  });

  it('should let only the organizer set it up, with sane values', async () => {
    const { owner, groupId, players } = await santaGroup(['Ira']);
    await api()
      .put(`/groups/${groupId}/santa`)
      .set('authorization', players[0].auth)
      .send({ drawAt: later() })
      .expect(403);
    await api().put(`/groups/${groupId}/santa`).set('authorization', owner).send({ drawAt: 'soon' }).expect(400);
    await api()
      .put(`/groups/${groupId}/santa`)
      .set('authorization', owner)
      .send({ drawAt: later(), budget: 'x'.repeat(61) })
      .expect(400);
    const shown = await view(groupId, players[0].auth);
    expect(shown).toMatchObject({ enabled: true, budget: 'до 500 грн', exchangeDate: '2027-12-24', participants: 0 });
  });

  it('should take part by choice, with a wishlist, and let one leave before the draw', async () => {
    const { groupId, players } = await santaGroup(['Ira', 'Oleh']);
    expect((await optIn(groupId, players[0], '   ')).status).toBe(400);
    expect((await optIn(groupId, players[0])).status).toBe(200);
    expect(await view(groupId, players[0].auth)).toMatchObject({ participants: 1, me: { wishlist: 'книжки, чай' } });
    expect((await view(groupId, players[1].auth)).me).toBeUndefined();

    await api().delete(`/groups/${groupId}/santa/me`).set('authorization', players[0].auth).expect(204);
    expect((await view(groupId, players[1].auth)).participants).toBe(0);
  });

  it('should refuse to draw fewer than three', async () => {
    const { owner, groupId, players } = await santaGroup(['Ira', 'Oleh']);
    await optIn(groupId, players[0]);
    await optIn(groupId, players[1]);
    const response = await api().post(`/groups/${groupId}/santa/draw`).set('authorization', owner);
    expect(response.status).toBe(422);
    expect(response.body.message).toBe('santa_too_few');
  });

  it('should draw once and show each giver only their own receiver', async () => {
    const { owner, groupId, players } = await santaGroup(['Ira', 'Oleh', 'Maria', 'Taras']);
    for (const [i, player] of players.slice(0, 3).entries()) {
      await optIn(groupId, player, `wish ${i}`);
    }
    await api().post(`/groups/${groupId}/santa/draw`).set('authorization', owner).expect(201);
    await api().post(`/groups/${groupId}/santa/draw`).set('authorization', owner).expect(409);

    const receivers = new Set<string>();
    for (const player of players.slice(0, 3)) {
      const shown = await view(groupId, player.auth);
      expect(shown.drawn).toBe(true);
      expect(new Date(shown.drawnAt).getTime()).not.toBeNaN();
      expect(shown.assignment.memberId).not.toBe(player.memberId);
      expect(shown.assignment.wishlist).toMatch(/^wish \d$/);
      expect(JSON.stringify(shown)).not.toContain('receiverMemberId');
      receivers.add(shown.assignment.memberId);
    }
    expect(receivers.size).toBe(3);
    const outsider = await view(groupId, players[3].auth);
    expect(outsider.assignment).toBeUndefined();
    const organizer = await view(groupId, owner);
    expect(organizer.assignment).toBeUndefined();
    expect(organizer.names.sort()).toEqual(['Ira', 'Maria', 'Oleh']);
    expect((await optIn(groupId, players[3])).status).toBe(409);

    const bells = app.get<NotificationRepository>(NOTIFICATIONS);
    for (const player of players.slice(0, 3)) {
      expect((await bells.list(groupId, player.memberId, 20)).map((n) => n.kind)).toContain('santa_drawn');
    }
  });

  it('should pass up to three anonymous hints to the receiver', async () => {
    const { owner, groupId, players } = await santaGroup(['Ira', 'Oleh', 'Maria']);
    for (const player of players) {
      await optIn(groupId, player);
    }
    await api().post(`/groups/${groupId}/santa/draw`).set('authorization', owner).expect(201);
    const giver = players[0];
    const receiverId = (await view(groupId, giver.auth)).assignment.memberId;
    const receiver = players.find((p) => p.memberId === receiverId)!;

    for (const text of ['Я люблю зелений', 'Я поруч щодня', 'Ти вгадаєш']) {
      await api().post(`/groups/${groupId}/santa/hints`).set('authorization', giver.auth).send({ text }).expect(201);
    }
    await api()
      .post(`/groups/${groupId}/santa/hints`)
      .set('authorization', giver.auth)
      .send({ text: 'ще' })
      .expect(422);
    await api().post(`/groups/${groupId}/santa/hints`).set('authorization', giver.auth).send({ text: ' ' }).expect(400);

    const shown = await view(groupId, receiver.auth);
    expect(shown.hintsReceived).toEqual(['Я люблю зелений', 'Я поруч щодня', 'Ти вгадаєш']);
    expect(JSON.stringify(shown)).not.toContain('Ira');
    expect((await view(groupId, giver.auth)).assignment.hintsSent).toHaveLength(3);
    // The bell list must not carry the giver either, not even inside an entry's id.
    const bell = await api().get(`/groups/${groupId}/notifications`).set('authorization', receiver.auth).expect(200);
    expect(bell.body.items.filter((item: { kind: string }) => item.kind === 'santa_hint')).toHaveLength(3);
    expect(JSON.stringify(bell.body)).not.toContain(giver.memberId);
  });

  it('should reveal who gave to whom only from the exchange day', async () => {
    const { owner, groupId, players } = await santaGroup(['Ira', 'Oleh', 'Maria']);
    for (const player of players) {
      await optIn(groupId, player);
    }
    await api().post(`/groups/${groupId}/santa/draw`).set('authorization', owner).expect(201);
    expect((await view(groupId, players[0].auth)).revealedGiver).toBeUndefined();

    await api()
      .put(`/groups/${groupId}/santa`)
      .set('authorization', owner)
      .send({ drawAt: later(), exchangeDate: '2020-01-01' })
      .expect(200);

    const shown = await view(groupId, players[0].auth);
    expect(['Oleh', 'Maria']).toContain(shown.revealedGiver.displayName);
  });

  it('should draw on the date from the tick, or tell the organizer there are too few', async () => {
    const full = await santaGroup(['Ira', 'Oleh', 'Maria']);
    const thin = await santaGroup(['Ira', 'Oleh']);
    for (const player of full.players) {
      await optIn(full.groupId, player);
    }
    for (const player of thin.players) {
      await optIn(thin.groupId, player);
    }
    await app.get(SantaService).run(new Date(Date.now() + 8 * 24 * 3600 * 1000));

    expect((await view(full.groupId, full.players[0].auth)).drawn).toBe(true);
    expect((await view(thin.groupId, thin.players[0].auth)).drawn).toBe(false);
    expect((await view(thin.groupId, thin.players[0].auth)).drawnAt).toBeUndefined();
    const ownerUid = (await app.get(GROUPS).get(thin.groupId))!.ownerUid;
    const bell = await app.get<NotificationRepository>(NOTIFICATIONS).list(thin.groupId, organizerKey(ownerUid), 20);
    expect(bell.map((n) => n.kind)).toContain('santa_too_few');
  });

  it('should close the ring when a participant is removed after the draw', async () => {
    const { owner, groupId, players } = await santaGroup(['Ira', 'Oleh', 'Maria', 'Taras']);
    for (const player of players) {
      await optIn(groupId, player);
    }
    await api().post(`/groups/${groupId}/santa/draw`).set('authorization', owner).expect(201);
    const leaving = players[1];
    await api().post(`/groups/${groupId}/members/${leaving.memberId}/remove`).set('authorization', owner).expect(204);

    const entries = await app.get<SantaRepository>(SANTA).list(groupId);
    expect(entries.map((e) => e.memberId)).not.toContain(leaving.memberId);
    expect(entries.map((e) => e.receiverMemberId)).not.toContain(leaving.memberId);
    expect(new Set(entries.map((e) => e.receiverMemberId)).size).toBe(3);
    expect(await app.get(MEMBERS).get(groupId, leaving.memberId)).toBeDefined();
  });

  it('should cancel Santa without naming anyone when a removal after the draw leaves fewer than three', async () => {
    const { owner, groupId, players } = await santaGroup(['Ira', 'Oleh', 'Maria']);
    for (const player of players) {
      await optIn(groupId, player);
    }
    await api().post(`/groups/${groupId}/santa/draw`).set('authorization', owner).expect(201);
    const [leaving, ...staying] = players;
    await api().post(`/groups/${groupId}/members/${leaving.memberId}/remove`).set('authorization', owner).expect(204);

    expect(await app.get<SantaRepository>(SANTA).list(groupId)).toEqual([]);
    expect(await view(groupId, staying[0].auth)).toEqual({ enabled: false });
    const ownerUid = (await app.get(GROUPS).get(groupId))!.ownerUid;
    const bells = app.get<NotificationRepository>(NOTIFICATIONS);
    for (const addressee of [...staying.map((p) => p.memberId), organizerKey(ownerUid)]) {
      const cancelled = (await bells.list(groupId, addressee, 20)).filter((n) => n.kind === 'santa_cancelled');
      expect(cancelled).toHaveLength(1);
      expect(JSON.stringify(cancelled)).not.toContain(leaving.memberId);
      expect(cancelled[0].actorMemberId).toBeUndefined();
    }
  });

  it('should cancel Santa when two removals at once leave fewer than three', async () => {
    const { owner, groupId, players } = await santaGroup(['Ira', 'Oleh', 'Maria', 'Taras']);
    for (const player of players) {
      await optIn(groupId, player);
    }
    await api().post(`/groups/${groupId}/santa/draw`).set('authorization', owner).expect(201);
    await Promise.all(
      players
        .slice(2)
        .map((p) =>
          api().post(`/groups/${groupId}/members/${p.memberId}/remove`).set('authorization', owner).expect(204),
        ),
    );

    expect(await view(groupId, players[0].auth)).toEqual({ enabled: false });
    expect(await app.get<SantaRepository>(SANTA).list(groupId)).toEqual([]);
    const bells = app.get<NotificationRepository>(NOTIFICATIONS);
    for (const gone of players.slice(2)) {
      expect((await bells.list(groupId, gone.memberId, 20)).map((n) => n.kind)).not.toContain('santa_cancelled');
    }
  });

  it('should cancel Santa when a participant deletes their data after the draw', async () => {
    const { owner, groupId, players } = await santaGroup(['Ira', 'Oleh', 'Maria']);
    for (const player of players) {
      await optIn(groupId, player);
    }
    await api().post(`/groups/${groupId}/santa/draw`).set('authorization', owner).expect(201);
    await api().delete(`/groups/${groupId}/me`).set('authorization', players[0].auth).expect(204);
    expect(await view(groupId, players[1].auth)).toEqual({ enabled: false });
  });

  it('should tell an organizer who plays about the cancellation once', async () => {
    const { owner, groupId, token } = await fixture.startedGame({ playsToo: true });
    await api().put(`/groups/${groupId}/santa`).set('authorization', owner).send({ drawAt: later() }).expect(200);
    const players = [await fixture.join(token, 'Ira'), await fixture.join(token, 'Oleh')];
    await api().put(`/groups/${groupId}/santa/me`).set('authorization', owner).send({ wishlist: 'чай' }).expect(200);
    for (const player of players) {
      await optIn(groupId, player);
    }
    await api().post(`/groups/${groupId}/santa/draw`).set('authorization', owner).expect(201);
    await api()
      .post(`/groups/${groupId}/members/${players[0].memberId}/remove`)
      .set('authorization', owner)
      .expect(204);

    const group = (await app.get(GROUPS).get(groupId))!;
    const organizerMember = (await app.get<MemberRepository>(MEMBERS).list(groupId)).find(
      (m) => m.organizerUid === group.ownerUid,
    )!;
    const bells = app.get<NotificationRepository>(NOTIFICATIONS);
    const count = async (addressee: string) =>
      (await bells.list(groupId, addressee, 20)).filter((n) => n.kind === 'santa_cancelled').length;
    expect((await count(organizerMember.id)) + (await count(organizerKey(group.ownerUid)))).toBe(1);
  });

  it('should keep Santa when a removal after the exchange day leaves fewer than three', async () => {
    const { owner, groupId, players } = await santaGroup(['Ira', 'Oleh', 'Maria']);
    const yesterday = new Intl.DateTimeFormat('en-CA', { timeZone: 'Europe/Kyiv' }).format(
      new Date(Date.now() - 24 * 3600 * 1000),
    );
    await api()
      .put(`/groups/${groupId}/santa`)
      .set('authorization', owner)
      .send({ drawAt: later(), exchangeDate: yesterday })
      .expect(200);
    for (const player of players) {
      await optIn(groupId, player);
    }
    await api().post(`/groups/${groupId}/santa/draw`).set('authorization', owner).expect(201);
    await api()
      .post(`/groups/${groupId}/members/${players[0].memberId}/remove`)
      .set('authorization', owner)
      .expect(204);

    const after = await view(groupId, players[1].auth);
    expect(after.enabled).toBe(true);
    expect(after.drawn).toBe(true);
  });

  it('should keep Santa when a removal before the draw leaves fewer than three', async () => {
    const { owner, groupId, players } = await santaGroup(['Ira', 'Oleh', 'Maria']);
    for (const player of players) {
      await optIn(groupId, player);
    }
    await api()
      .post(`/groups/${groupId}/members/${players[0].memberId}/remove`)
      .set('authorization', owner)
      .expect(204);
    expect((await view(groupId, players[1].auth)).enabled).toBe(true);
  });
});
