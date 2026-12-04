import { randomBytes } from 'node:crypto';
import {
  Cell,
  Comment,
  Complaint,
  Group,
  Like,
  Member,
  Notification,
  Report,
  SantaEntry,
  Session,
  Submission,
  defaultGroupSettings,
  nameKeyOf,
} from './models';
import {
  CellRepository,
  CommentRepository,
  ComplaintRepository,
  GroupRepository,
  LikeRepository,
  MemberRepository,
  NameTakenError,
  AccountTakenError,
  TelegramTakenError,
  NotificationRepository,
  OrganizerRepository,
  ReportRepository,
  SantaRepository,
  SessionRepository,
  SubmissionRepository,
} from './repositories';

export interface RepositorySet {
  cells: CellRepository;
  groups: GroupRepository;
  members: MemberRepository;
  sessions: SessionRepository;
  submissions: SubmissionRepository;
  complaints: ComplaintRepository;
  reports: ReportRepository;
  likes: LikeRepository;
  comments: CommentRepository;
  notifications: NotificationRepository;
  santa: SantaRepository;
  organizers: OrganizerRepository;
}

let counter = 0;
// Random part against other test processes sharing the emulator; fixed-width counter so that two
// concatenations can never spell the same id (time "ab"+"10" used to equal time "ab1"+"0").
const nextId = (prefix: string): string =>
  `${prefix}${randomBytes(5).toString('hex')}${(counter++).toString(36).padStart(5, '0')}`;

export function aGroup(overrides: Partial<Group> = {}): Group {
  return {
    id: nextId('g'),
    ownerUid: 'owner-1',
    name: 'Office',
    timezone: 'Europe/Kyiv',
    status: 'draft',
    settings: { ...defaultGroupSettings },
    inviteTokenHash: nextId('hash'),
    inviteClosed: false,
    createdAt: new Date(),
    ...overrides,
  };
}

export function aMember(groupId: string, displayName: string, overrides: Partial<Member> = {}): Member {
  return {
    id: nextId('m'),
    groupId,
    displayName: displayName.trim(),
    nameKey: nameKeyOf(displayName),
    status: 'active',
    isOrganizer: false,
    createdAt: new Date(),
    ...overrides,
  };
}

export function aCell(groupId: string, dayIndex: number, overrides: Partial<Cell> = {}): Cell {
  return {
    groupId,
    dayIndex,
    task: { kind: 'catalog', taskId: `task-${dayIndex}` },
    opensAt: new Date(Date.UTC(2026, 11, 1 + dayIndex, 7)),
    state: 'closed',
    ...overrides,
  };
}

export function aSubmission(
  groupId: string,
  dayIndex: number,
  memberId: string,
  overrides: Partial<Submission> = {},
): Submission {
  return {
    groupId,
    dayIndex,
    memberId,
    version: nextId('v'),
    photoPath: `groups/${groupId}/cells/0${dayIndex}/${memberId}/v/photo.jpg`,
    blurPath: `groups/${groupId}/cells/0${dayIndex}/${memberId}/v/blur.jpg`,
    width: 1600,
    height: 1200,
    submittedAt: new Date('2026-12-01T08:00:00Z'),
    updatedAt: new Date('2026-12-01T08:00:00Z'),
    source: 'camera',
    flags: { takenBefore: false },
    status: 'visible',
    ...overrides,
  };
}

export function aComplaint(groupId: string, dayIndex: number, author: string, complainer: string): Complaint {
  return {
    id: `0${dayIndex}_${author}_${complainer}`,
    groupId,
    dayIndex,
    authorMemberId: author,
    complainerMemberId: complainer,
    reason: 'other',
    status: 'open',
    createdAt: new Date('2026-12-02T08:00:00Z'),
  };
}

export function aCommentReport(groupId: string, commentId: string, writer: string, reporter: string): Report {
  return {
    id: `c_${commentId}_${reporter}`,
    groupId,
    target: 'comment',
    targetMemberId: writer,
    reporterMemberId: reporter,
    commentId,
    dayIndex: 1,
    photoAuthorId: 'p',
    reason: 'other',
    status: 'open',
    createdAt: new Date('2026-12-04T08:00:00Z'),
  };
}

export function aBlockReport(groupId: string, blocked: string, reporter: string): Report {
  return {
    id: `m_${blocked}_${reporter}`,
    groupId,
    target: 'member',
    targetMemberId: blocked,
    reporterMemberId: reporter,
    reason: 'other',
    status: 'open',
    createdAt: new Date('2026-12-04T08:00:00Z'),
  };
}

export function aComment(
  groupId: string,
  dayIndex: number,
  author: string,
  commenter: string,
  overrides: Partial<Comment> = {},
): Comment {
  return {
    id: nextId('c'),
    groupId,
    dayIndex,
    authorMemberId: author,
    memberId: commenter,
    text: 'Nice!',
    createdAt: new Date('2026-12-02T09:00:00Z'),
    ...overrides,
  };
}

export function aNotification(
  groupId: string,
  memberId: string,
  key: string,
  overrides: Partial<Notification> = {},
): Notification {
  return {
    id: `${memberId}_${key}`,
    groupId,
    memberId,
    kind: 'day_opened',
    dayIndex: 0,
    createdAt: new Date('2026-12-02T09:00:00Z'),
    ...overrides,
  };
}

export function aLike(groupId: string, dayIndex: number, author: string, liker: string): Like {
  return {
    groupId,
    dayIndex,
    authorMemberId: author,
    likerMemberId: liker,
    createdAt: new Date('2026-12-02T09:00:00Z'),
  };
}

function aSession(subjectId: string): Session {
  return {
    id: nextId('s'),
    subject: { kind: 'member', id: subjectId, groupId: 'g' },
    refreshTokenHash: 'h',
    deviceInfo: 'test',
    createdAt: new Date(),
  };
}

/** Behaviour every repository implementation must share. */
export function describeRepositories(name: string, factory: () => Promise<RepositorySet>): void {
  describe(`${name} repositories`, () => {
    let repos: RepositorySet;

    beforeEach(async () => {
      repos = await factory();
    });

    it('should forget the members of a group and free their names', async () => {
      const group = aGroup();
      const other = aGroup();
      await repos.groups.create(group);
      await repos.groups.create(other);
      const gone = await repos.members.createUnique(aMember(group.id, 'Olena'));
      await repos.members.updateSecrets(group.id, gone.id, { pinHash: 'secret' });
      const kept = await repos.members.createUnique(aMember(other.id, 'Olena'));

      await repos.members.deleteAll(group.id);

      expect(await repos.members.list(group.id)).toEqual([]);
      expect(await repos.members.findByName(group.id, nameKeyOf('Olena'))).toBeUndefined();
      expect((await repos.members.secrets(group.id, gone.id)).pinHash).toBeUndefined();
      expect((await repos.members.list(other.id)).map((m) => m.id)).toEqual([kept.id]);
    });

    it('should list only groups whose requested deletion is due', async () => {
      const due = aGroup({ deletion: { requestedAt: new Date(1000), executeAt: new Date(2000) } });
      const later = aGroup({ deletion: { requestedAt: new Date(1000), executeAt: new Date(9000) } });
      const none = aGroup();
      for (const group of [due, later, none]) {
        await repos.groups.create(group);
      }

      expect((await repos.groups.listDeletionDue(new Date(5000))).map((g) => g.id)).toEqual([due.id]);
    });

    it('should let a chat link code be used once, even by two chats at the same time', async () => {
      const group = aGroup({
        telegramLink: { secretHash: 'h1', expiresAt: new Date(9000) },
        telegramLostAt: new Date(500),
      });
      await repos.groups.create(group);

      expect(await repos.groups.consumeTelegramLink(group.id, 'wrong', '-1', new Date(1000))).toBe(false);
      expect(await repos.groups.consumeTelegramLink(group.id, 'h1', '-1', new Date(9001))).toBe(false);
      const results = await Promise.all([
        repos.groups.consumeTelegramLink(group.id, 'h1', '-1', new Date(1000)),
        repos.groups.consumeTelegramLink(group.id, 'h1', '-2', new Date(1000)),
      ]);

      expect(results.filter(Boolean)).toHaveLength(1);
      const stored = await repos.groups.get(group.id);
      expect(stored?.telegramLink).toBeUndefined();
      expect(stored?.telegramChatId).toBe(results[0] ? '-1' : '-2');
      expect(stored?.telegramLostAt).toBeUndefined();
    });

    it('should list the Santa draws that are due and not done', async () => {
      const due = aGroup({ santa: { drawAt: new Date(2000) } });
      const drawn = aGroup({ santa: { drawAt: new Date(2000), drawnAt: new Date(2500) } });
      const tooFew = aGroup({ santa: { drawAt: new Date(2000), tooFewAt: new Date(2500) } });
      const later = aGroup({ santa: { drawAt: new Date(9000) } });
      for (const group of [due, drawn, tooFew, later, aGroup()]) {
        await repos.groups.create(group);
      }

      expect((await repos.groups.listSantaDue(new Date(5000))).map((g) => g.id)).toEqual([due.id]);
    });

    it('should list only groups whose retention check is due', async () => {
      const due = aGroup({ retentionCheckAt: new Date(2000) });
      const later = aGroup({ retentionCheckAt: new Date(9000) });
      const none = aGroup();
      for (const group of [due, later, none]) {
        await repos.groups.create(group);
      }

      expect((await repos.groups.listRetentionDue(new Date(5000))).map((g) => g.id)).toEqual([due.id]);
    });

    it('should list only groups whose held chat messages are due', async () => {
      const due = aGroup({ chatQueue: { sendAt: new Date(2000), texts: ['a'] } });
      const later = aGroup({ chatQueue: { sendAt: new Date(9000), texts: ['b'] } });
      const none = aGroup();
      for (const group of [due, later, none]) {
        await repos.groups.create(group);
      }

      expect((await repos.groups.listChatDue(new Date(5000))).map((g) => g.id)).toEqual([due.id]);
    });

    it('should change the webhook in one step, or turn it off with the time', async () => {
      const hook = { kind: 'slack' as const, sealed: 'v1.a.b.c', hint: 'h', failures: 0 };
      const group = aGroup({ chatWebhook: hook });
      await repos.groups.create(group);

      expect(await repos.groups.changeChatWebhook(group.id, () => undefined)).toBe(false);
      expect(
        await repos.groups.changeChatWebhook(group.id, (current) => ({
          hook: { ...current!, failures: 2, queue: { sendAt: new Date(3000), items: [{ text: 't', url: 'u' }] } },
        })),
      ).toBe(true);
      expect((await repos.groups.get(group.id))?.chatWebhook).toEqual({
        ...hook,
        failures: 2,
        queue: { sendAt: new Date(3000), items: [{ text: 't', url: 'u' }] },
      });

      await repos.groups.changeChatWebhook(group.id, (current) => ({ hook: { ...current!, queue: undefined } }));
      expect((await repos.groups.get(group.id))?.chatWebhook).toEqual({ ...hook, failures: 2 });

      await repos.groups.changeChatWebhook(group.id, () => ({ hook: undefined, lostAt: new Date(4000) }));
      const off = await repos.groups.get(group.id);
      expect(off?.chatWebhook).toBeUndefined();
      expect(off?.chatWebhookLostAt).toEqual(new Date(4000));
      expect(await repos.groups.changeChatWebhook('missing', () => ({ hook: undefined }))).toBe(false);
    });

    it('should list only groups whose webhook news is due', async () => {
      const hook = (sendAt?: Date) => ({
        kind: 'slack' as const,
        sealed: 'v1.a.b.c',
        hint: 'hooks.slack.com…/abcd',
        failures: 0,
        ...(sendAt ? { queue: { sendAt, items: [{ text: 'a', url: 'https://app.test' }] } } : {}),
      });
      const due = aGroup({ chatWebhook: hook(new Date(2000)) });
      const later = aGroup({ chatWebhook: hook(new Date(9000)) });
      const idle = aGroup({ chatWebhook: hook() });
      for (const group of [due, later, idle, aGroup()]) {
        await repos.groups.create(group);
      }

      expect((await repos.groups.listWebhookDue(new Date(5000))).map((g) => g.id)).toEqual([due.id]);
    });

    it('should delete a group and leave other groups alone', async () => {
      const group = aGroup();
      const other = aGroup();
      await repos.groups.create(group);
      await repos.groups.create(other);
      await repos.cells.replaceAll(other.id, [aCell(other.id, 0)]);

      await repos.groups.delete(group.id);
      await repos.groups.delete(group.id);

      expect(await repos.groups.get(group.id)).toBeUndefined();
      expect(await repos.groups.get(other.id)).toBeDefined();
      expect(await repos.cells.list(other.id)).toHaveLength(1);
    });

    it('should keep names unique per group under concurrency', async () => {
      const group = aGroup();
      await repos.groups.create(group);
      const results = await Promise.allSettled([
        repos.members.createUnique(aMember(group.id, ' Olena ')),
        repos.members.createUnique(aMember(group.id, 'olena')),
      ]);
      const fulfilled = results.filter((r) => r.status === 'fulfilled');
      const rejected = results.filter((r): r is PromiseRejectedResult => r.status === 'rejected');
      expect(fulfilled).toHaveLength(1);
      expect(rejected).toHaveLength(1);
      expect(rejected[0].reason).toBeInstanceOf(NameTakenError);
      expect(await repos.members.list(group.id)).toHaveLength(1);
    });

    it('should keep a Telegram account bound to one member per group under concurrency', async () => {
      const group = aGroup();
      const other = aGroup();
      await repos.groups.create(group);
      await repos.groups.create(other);
      const results = await Promise.allSettled([
        repos.members.createUnique(aMember(group.id, 'Ira', { telegramUserId: '42' })),
        repos.members.createUnique(aMember(group.id, 'Taras', { telegramUserId: '42' })),
      ]);
      const rejected = results.filter((r): r is PromiseRejectedResult => r.status === 'rejected');
      expect(rejected).toHaveLength(1);
      expect(rejected[0].reason).toBeInstanceOf(TelegramTakenError);
      expect(await repos.members.list(group.id)).toHaveLength(1);
      await expect(
        repos.members.createUnique(aMember(other.id, 'Ira', { telegramUserId: '42' })),
      ).resolves.toBeDefined();
    });

    it('should link a Google or Apple account to one member per group, even for two links at once', async () => {
      const group = aGroup();
      await repos.groups.create(group);
      const ira = await repos.members.createUnique(aMember(group.id, 'Ira'));
      const taras = await repos.members.createUnique(aMember(group.id, 'Taras'));
      const account = (at: number) => ({ uid: 'g-1', provider: 'google' as const, linkedAt: new Date(at) });

      const results = await Promise.allSettled([
        repos.members.update(group.id, ira.id, { account: account(1) }),
        repos.members.update(group.id, taras.id, { account: account(2) }),
      ]);
      const rejected = results.filter((r): r is PromiseRejectedResult => r.status === 'rejected');
      expect(rejected).toHaveLength(1);
      expect(rejected[0].reason).toBeInstanceOf(AccountTakenError);
      const linked = (await repos.members.list(group.id)).filter((m) => m.account?.uid === 'g-1');
      expect(linked).toHaveLength(1);

      // Unlinking frees the account; linking it again to the same member is no conflict.
      await repos.members.update(group.id, linked[0].id, { account: account(3) });
      await repos.members.update(group.id, linked[0].id, { account: undefined });
      const other = linked[0].id === ira.id ? taras : ira;
      await expect(repos.members.update(group.id, other.id, { account: account(4) })).resolves.toBeUndefined();
    });

    it('should tell whether an account is linked to a member of any group who still plays', async () => {
      const first = aGroup();
      const second = aGroup();
      await repos.groups.create(first);
      await repos.groups.create(second);
      const uid = `g-${Math.random().toString(36).slice(2)}`;
      const account = { uid, provider: 'google' as const, linkedAt: new Date(1) };
      const ira = await repos.members.createUnique(aMember(first.id, 'Ira'));
      const taras = await repos.members.createUnique(aMember(second.id, 'Taras'));
      expect(await repos.members.accountInUse(uid)).toBe(false);

      await repos.members.update(first.id, ira.id, { account });
      await repos.members.update(second.id, taras.id, { account });
      await repos.members.update(first.id, ira.id, { account: undefined });
      expect(await repos.members.accountInUse(uid)).toBe(true);
      expect((await repos.members.listByAccount(uid)).map((m) => m.account?.uid)).toEqual([uid]);

      await repos.members.update(second.id, taras.id, { status: 'removed' });
      expect(await repos.members.accountInUse(uid)).toBe(false);
    });

    it('should move, refuse and free a Telegram binding on update', async () => {
      const group = aGroup();
      await repos.groups.create(group);
      const ira = await repos.members.createUnique(aMember(group.id, 'Ira', { telegramUserId: '1' }));
      const taras = await repos.members.createUnique(aMember(group.id, 'Taras'));

      await expect(repos.members.update(group.id, taras.id, { telegramUserId: '1' })).rejects.toBeInstanceOf(
        TelegramTakenError,
      );
      await repos.members.update(group.id, ira.id, { telegramUserId: '2' });
      await repos.members.update(group.id, taras.id, { telegramUserId: '1' });
      await repos.members.update(group.id, ira.id, { telegramUserId: undefined });
      await expect(
        repos.members.createUnique(aMember(group.id, 'Olena', { telegramUserId: '2' })),
      ).resolves.toBeDefined();
      expect((await repos.members.get(group.id, taras.id))?.telegramUserId).toBe('1');
    });

    it('should accept names that are awkward as storage keys', async () => {
      const group = aGroup();
      await repos.groups.create(group);
      for (const name of ['.', '..', '__init__', 'a/b', 'Олена']) {
        await expect(repos.members.createUnique(aMember(group.id, name))).resolves.toBeDefined();
      }
      expect((await repos.members.findByName(group.id, '..'))?.displayName).toBe('..');
    });

    it('should set and clear a member avatar', async () => {
      const group = aGroup();
      await repos.groups.create(group);
      const member = aMember(group.id, 'Olena');
      await repos.members.createUnique(member);
      await repos.members.update(group.id, member.id, { avatar: 'av03' });
      expect((await repos.members.get(group.id, member.id))?.avatar).toBe('av03');
      await repos.members.update(group.id, member.id, { avatar: undefined });
      expect((await repos.members.get(group.id, member.id))?.avatar).toBeUndefined();
    });

    it('should allow the same name in another group', async () => {
      const first = aGroup();
      const second = aGroup();
      await repos.groups.create(first);
      await repos.groups.create(second);
      await repos.members.createUnique(aMember(first.id, 'Olena'));
      await expect(repos.members.createUnique(aMember(second.id, 'Olena'))).resolves.toBeDefined();
    });

    it('should release the old name and reserve the new one on rename', async () => {
      const group = aGroup();
      await repos.groups.create(group);
      const olena = await repos.members.createUnique(aMember(group.id, 'Olena'));
      await repos.members.createUnique(aMember(group.id, 'Taras'));
      await expect(
        repos.members.update(group.id, olena.id, { displayName: 'Taras', nameKey: nameKeyOf('Taras') }),
      ).rejects.toBeInstanceOf(NameTakenError);
      await repos.members.update(group.id, olena.id, { displayName: 'Lena', nameKey: nameKeyOf('Lena') });
      await expect(repos.members.createUnique(aMember(group.id, 'Olena'))).resolves.toBeDefined();
      expect((await repos.members.findByName(group.id, 'lena'))?.id).toBe(olena.id);
    });

    it('should find a group by invite hash', async () => {
      const group = aGroup({ inviteTokenHash: 'abc123' });
      await repos.groups.create(group);
      expect((await repos.groups.findByInviteHash('abc123'))?.id).toBe(group.id);
      await repos.groups.update(group.id, { inviteTokenHash: 'def456' });
      expect(await repos.groups.findByInviteHash('abc123')).toBeUndefined();
      expect((await repos.groups.findByInviteHash('def456'))?.id).toBe(group.id);
    });

    it('should revoke all sessions of a subject', async () => {
      const mine = [aSession('member-a'), aSession('member-a')];
      const other = aSession('member-b');
      for (const session of [...mine, other]) {
        await repos.sessions.create(session);
      }
      const at = new Date();
      await repos.sessions.revokeAllFor('member-a', at);
      for (const session of mine) {
        expect((await repos.sessions.get(session.id))?.revokedAt?.getTime()).toBe(at.getTime());
      }
      expect((await repos.sessions.get(other.id))?.revokedAt).toBeUndefined();
    });

    it('should delete all sessions of a subject and leave others', async () => {
      const mine = [aSession('member-c'), aSession('member-c')];
      const other = aSession('member-d');
      for (const session of [...mine, other]) {
        await repos.sessions.create(session);
      }
      await repos.sessions.deleteAllFor('member-c');
      for (const session of mine) {
        expect(await repos.sessions.get(session.id)).toBeUndefined();
      }
      expect(await repos.sessions.get(other.id)).toBeDefined();
    });

    it('should start member secrets with zero failures', async () => {
      const group = aGroup();
      await repos.groups.create(group);
      const member = await repos.members.createUnique(aMember(group.id, 'Olena'));
      expect(await repos.members.secrets(group.id, member.id)).toEqual({ pinFailures: 0 });
      await repos.members.updateSecrets(group.id, member.id, { pinHash: 'x', pinFailures: 2 });
      expect(await repos.members.secrets(group.id, member.id)).toEqual({ pinHash: 'x', pinFailures: 2 });
    });

    it('should hand out at most 5 PIN attempts to parallel callers, then lock', async () => {
      const group = aGroup();
      await repos.groups.create(group);
      const member = await repos.members.createUnique(aMember(group.id, 'Olena'));
      await repos.members.updateSecrets(group.id, member.id, { pinHash: 'h' });
      const now = new Date(Date.UTC(2026, 11, 1));
      const results = await Promise.all(
        Array.from({ length: 12 }, () => repos.members.reservePinAttempt(group.id, member.id, now, 5, 900_000)),
      );
      expect(results.filter((r) => r.kind === 'attempt')).toHaveLength(5);
      expect(results.filter((r) => r.kind === 'locked')).toHaveLength(7);
      const secrets = await repos.members.secrets(group.id, member.id);
      expect(secrets.pinFailures).toBe(5);
      expect(secrets.lockedUntil?.getTime()).toBe(now.getTime() + 900_000);
      // Twelve transactions on one document queue up on the Firestore emulator for a few seconds.
    }, 30_000);

    describe('organizer game summaries', () => {
      const summary = (groupId: string, day: number) => ({
        groupId,
        groupName: `Group ${groupId}`,
        finishedAt: new Date(Date.UTC(2026, 11, day)),
        days: 7,
        active: 10,
        playedShare: 0.8,
        averageShare: 0.5,
        photos: 35,
      });

      it('should keep one summary per group, the newest ten, and survive a new sign-in', async () => {
        const uid = `org-${Math.random().toString(36).slice(2)}`;
        await repos.organizers.upsert({ uid, email: `${uid}@example.com`, createdAt: new Date() });
        for (let day = 1; day <= 12; day++) {
          await repos.organizers.saveGameSummary(uid, summary(`g${day}`, day));
        }
        await repos.organizers.saveGameSummary(uid, { ...summary('g12', 12), photos: 40 });
        await repos.organizers.upsert({ uid, email: `${uid}@example.com`, displayName: 'New', createdAt: new Date() });
        const saved = (await repos.organizers.get(uid))?.gameSummaries ?? [];
        expect(saved.map((item) => item.groupId)).toEqual([
          'g12',
          'g11',
          'g10',
          'g9',
          'g8',
          'g7',
          'g6',
          'g5',
          'g4',
          'g3',
        ]);
        expect(saved[0].photos).toBe(40);
        expect(saved[0].finishedAt).toEqual(new Date(Date.UTC(2026, 11, 12)));
      });
    });

    describe('jokers', () => {
      it('should spend an earned joker once per day and refuse a second one for the same day', async () => {
        const group = aGroup();
        await repos.groups.create(group);
        const member = await repos.members.createUnique(aMember(group.id, 'Olena'));
        expect(await repos.members.spendJoker(group.id, member.id, 2, { dayIndex: 3, kind: 'double' })).toBe('spent');
        expect(await repos.members.spendJoker(group.id, member.id, 2, { dayIndex: 3, kind: 'skip' })).toBe('day_used');
        expect(await repos.members.spendJoker(group.id, member.id, 2, { dayIndex: 4, kind: 'skip' })).toBe('spent');
        expect(await repos.members.spendJoker(group.id, member.id, 2, { dayIndex: 5, kind: 'skip' })).toBe('none');
        expect((await repos.members.get(group.id, member.id))?.jokers).toEqual({
          used: [
            { dayIndex: 3, kind: 'double' },
            { dayIndex: 4, kind: 'skip' },
          ],
          given: 0,
          received: 0,
        });
      });

      it('should let only one of parallel spends take the last joker', async () => {
        const group = aGroup();
        await repos.groups.create(group);
        const member = await repos.members.createUnique(aMember(group.id, 'Olena'));
        const results = await Promise.all(
          [1, 2, 3, 4, 5].map((dayIndex) =>
            repos.members.spendJoker(group.id, member.id, 1, { dayIndex, kind: 'double' }),
          ),
        );
        expect(results.filter((result) => result === 'spent')).toHaveLength(1);
      });

      it('should move a joker to another member and refuse a gift without one', async () => {
        const group = aGroup();
        await repos.groups.create(group);
        const giver = await repos.members.createUnique(aMember(group.id, 'Olena'));
        const taker = await repos.members.createUnique(aMember(group.id, 'Taras'));
        expect(await repos.members.giftJoker(group.id, giver.id, taker.id, 1)).toBe('given');
        expect(await repos.members.giftJoker(group.id, giver.id, taker.id, 1)).toBe('none');
        expect(await repos.members.spendJoker(group.id, giver.id, 1, { dayIndex: 0, kind: 'skip' })).toBe('none');
        expect(await repos.members.spendJoker(group.id, taker.id, 0, { dayIndex: 0, kind: 'skip' })).toBe('spent');
        expect((await repos.members.get(group.id, giver.id))?.jokers?.given).toBe(1);
      });
    });

    it('should start a fresh series after the lock expires', async () => {
      const group = aGroup();
      await repos.groups.create(group);
      const member = await repos.members.createUnique(aMember(group.id, 'Olena'));
      const lockedAt = new Date(Date.UTC(2026, 11, 1));
      await repos.members.updateSecrets(group.id, member.id, { pinHash: 'h', pinFailures: 5, lockedUntil: lockedAt });
      const later = new Date(lockedAt.getTime() + 1);
      const result = await repos.members.reservePinAttempt(group.id, member.id, later, 5, 900_000);
      expect(result).toEqual({ kind: 'attempt', attempt: 1, pinHash: 'h' });
    });

    it('should clear a secret field patched with undefined', async () => {
      const group = aGroup();
      await repos.groups.create(group);
      const member = await repos.members.createUnique(aMember(group.id, 'Olena'));
      await repos.members.updateSecrets(group.id, member.id, { pinHash: 'x', pinFailures: 5, lockedUntil: new Date() });
      await repos.members.updateSecrets(group.id, member.id, {
        pinHash: undefined,
        pinFailures: 0,
        lockedUntil: undefined,
      });
      const secrets = await repos.members.secrets(group.id, member.id);
      expect(secrets.pinHash).toBeUndefined();
      expect(secrets.lockedUntil).toBeUndefined();
      expect(secrets.pinFailures).toBe(0);
    });
    describe('submissions', () => {
      it('should keep a photo out of the final and back, and say when there is no photo', async () => {
        const group = aGroup();
        await repos.submissions.put(aSubmission(group.id, 0, 'author'), null);
        expect(await repos.submissions.setHideFromFinal(group.id, 0, 'author', true)).toBe(true);
        expect((await repos.submissions.get(group.id, 0, 'author'))?.hideFromFinal).toBe(true);
        expect(await repos.submissions.setHideFromFinal(group.id, 0, 'author', false)).toBe(true);
        expect((await repos.submissions.get(group.id, 0, 'author'))?.hideFromFinal).toBe(false);
        expect(await repos.submissions.setHideFromFinal(group.id, 1, 'author', true)).toBe(false);
      });

      it('should set a caption only on the version asked, and remove it with undefined', async () => {
        const group = aGroup();
        const photo = aSubmission(group.id, 0, 'author');
        await repos.submissions.put(photo, null);
        expect(await repos.submissions.setCaption(group.id, 0, 'author', photo.version, 'Ваза 🏺')).toBe('ok');
        expect((await repos.submissions.get(group.id, 0, 'author'))?.caption).toBe('Ваза 🏺');
        expect(await repos.submissions.setCaption(group.id, 0, 'author', 'other', 'Чашка')).toBe('mismatch');
        expect((await repos.submissions.get(group.id, 0, 'author'))?.caption).toBe('Ваза 🏺');
        expect(await repos.submissions.setCaption(group.id, 0, 'author', photo.version, undefined)).toBe('ok');
        expect(await repos.submissions.get(group.id, 0, 'author')).not.toHaveProperty('caption');
        expect(await repos.submissions.setCaption(group.id, 1, 'author', photo.version, 'x')).toBe('missing');
      });

      it('should keep each viewer of a photo once, with the first time, and ignore a photo that is gone', async () => {
        const group = aGroup();
        await repos.submissions.put(aSubmission(group.id, 0, 'author'), null);
        const first = new Date(Date.UTC(2026, 11, 1, 9));
        await Promise.all([
          repos.submissions.recordView(group.id, 0, 'author', 'v1', first),
          repos.submissions.recordView(group.id, 0, 'author', 'v2', first),
        ]);
        await repos.submissions.recordView(group.id, 0, 'author', 'v1', new Date(Date.UTC(2026, 11, 1, 10)));
        await repos.submissions.recordView(group.id, 0, 'nobody', 'v1', first);
        const viewers = (await repos.submissions.get(group.id, 0, 'author'))?.viewers ?? {};
        expect(Object.keys(viewers).sort()).toEqual(['v1', 'v2']);
        expect(viewers.v1).toEqual(first);
        expect(await repos.submissions.get(group.id, 0, 'nobody')).toBeUndefined();
      });

      it('should create a submission once when two creates race', async () => {
        const group = aGroup();
        const results = await Promise.all(
          Array.from({ length: 10 }, () => repos.submissions.put(aSubmission(group.id, 1, 'm1'), null)),
        );
        expect(results.filter((r) => r === 'created')).toHaveLength(1);
        expect(results.filter((r) => r === 'conflict')).toHaveLength(9);
      });

      it('should replace only when the expected version matches', async () => {
        const group = aGroup();
        const first = aSubmission(group.id, 1, 'm1');
        await repos.submissions.put(first, null);
        const second = aSubmission(group.id, 1, 'm1', { width: 800 });
        expect(await repos.submissions.put(second, 'wrong')).toBe('conflict');
        expect(await repos.submissions.put(second, first.version)).toBe('replaced');
        expect((await repos.submissions.get(group.id, 1, 'm1'))?.width).toBe(800);
        expect(await repos.submissions.put(aSubmission(group.id, 2, 'm1'), first.version)).toBe('conflict');
      });

      it('should round-trip dates, flags and an absent takenAt', async () => {
        const group = aGroup();
        const taken = aSubmission(group.id, 1, 'm1', {
          takenAt: new Date('2026-12-01T06:59:00Z'),
          flags: { takenBefore: true },
          source: 'gallery',
        });
        await repos.submissions.put(taken, null);
        expect(await repos.submissions.get(group.id, 1, 'm1')).toEqual(taken);
        await repos.submissions.put(aSubmission(group.id, 1, 'm2'), null);
        expect((await repos.submissions.get(group.id, 1, 'm2'))?.takenAt).toBeUndefined();
        expect(await repos.submissions.get(group.id, 1, 'nobody')).toBeUndefined();
      });

      it("should list a day and a member's submissions", async () => {
        const group = aGroup();
        await repos.submissions.put(aSubmission(group.id, 1, 'm1'), null);
        await repos.submissions.put(aSubmission(group.id, 1, 'm2'), null);
        await repos.submissions.put(aSubmission(group.id, 3, 'm1'), null);
        await repos.submissions.put(aSubmission(group.id, 9, 'm1'), null);
        expect((await repos.submissions.listDay(group.id, 1)).map((s) => s.memberId).sort()).toEqual(['m1', 'm2']);
        expect((await repos.submissions.listMember(group.id, 'm1', 5)).map((s) => s.dayIndex).sort()).toEqual([1, 3]);
      });

      it('should list the photos of every day of one group only', async () => {
        const group = aGroup();
        const other = aGroup();
        await repos.submissions.put(aSubmission(group.id, 0, 'm1'), null);
        await repos.submissions.put(aSubmission(group.id, 2, 'm2'), null);
        await repos.submissions.put(aSubmission(group.id, 2, 'm1'), null);
        await repos.submissions.put(aSubmission(group.id, 9, 'm1'), null);
        await repos.submissions.put(aSubmission(other.id, 0, 'm1'), null);
        const found = await repos.submissions.listByGroup(group.id, 5);
        expect(found.map((s) => `${s.dayIndex}:${s.memberId}`).sort()).toEqual(['0:m1', '2:m1', '2:m2']);
        expect(await repos.submissions.listByGroup(group.id, 0)).toEqual([]);
      });

      it('should refuse a replacement of a photo hidden in the meantime', async () => {
        const group = aGroup();
        const first = aSubmission(group.id, 1, 'm1');
        await repos.submissions.put(first, null);
        await repos.submissions.setStatus(group.id, 1, 'm1', 'hidden', new Date());
        const next = aSubmission(group.id, 1, 'm1');
        expect(await repos.submissions.put(next, first.version)).toBe('conflict');
        expect((await repos.submissions.get(group.id, 1, 'm1'))?.version).toBe(first.version);
      });

      it('should hide, restore and delete a submission', async () => {
        const group = aGroup();
        await repos.submissions.put(aSubmission(group.id, 1, 'm1'), null);
        const at = new Date('2026-12-02T10:00:00Z');
        expect(await repos.submissions.setStatus(group.id, 1, 'm1', 'hidden', at)).toBe(true);
        const hidden = await repos.submissions.get(group.id, 1, 'm1');
        expect(hidden?.status).toBe('hidden');
        expect(hidden?.hiddenAt).toEqual(at);
        expect(await repos.submissions.setStatus(group.id, 1, 'm1', 'visible', at)).toBe(true);
        expect((await repos.submissions.get(group.id, 1, 'm1'))?.hiddenAt).toBeUndefined();
        expect(await repos.submissions.setStatus(group.id, 1, 'nobody', 'hidden', at)).toBe(false);
        await repos.submissions.delete(group.id, 1, 'm1');
        expect(await repos.submissions.get(group.id, 1, 'm1')).toBeUndefined();
        await repos.submissions.delete(group.id, 1, 'm1');
      });
    });

    describe('comments', () => {
      it('should list the comments under one photo from the oldest', async () => {
        const group = aGroup();
        const late = aComment(group.id, 1, 'a', 'b', { text: 'second', createdAt: new Date('2026-12-02T10:00:00Z') });
        const early = aComment(group.id, 1, 'a', 'c', { text: 'first', createdAt: new Date('2026-12-02T09:00:00Z') });
        await repos.comments.add(late);
        await repos.comments.add(early);
        await repos.comments.add(aComment(group.id, 1, 'x', 'b'));
        await repos.comments.add(aComment(group.id, 2, 'a', 'b'));
        expect((await repos.comments.listForPhoto(group.id, 1, 'a')).map((c) => c.text)).toEqual(['first', 'second']);
      });

      it('should count the comments of each photo of a group', async () => {
        const group = aGroup();
        await repos.comments.add(aComment(group.id, 1, 'a', 'b'));
        await repos.comments.add(aComment(group.id, 1, 'a', 'c'));
        await repos.comments.add(aComment(group.id, 2, 'a', 'b'));
        await repos.comments.add(aComment(aGroup().id, 1, 'a', 'b'));
        const counts = await repos.comments.countsByGroup(group.id);
        expect(counts.get('1/a')).toBe(2);
        expect(counts.get('2/a')).toBe(1);
        expect(counts.size).toBe(2);
      });

      it('should leave out comments written by the excluded members', async () => {
        const group = aGroup();
        await repos.comments.add(aComment(group.id, 1, 'a', 'b'));
        await repos.comments.add(aComment(group.id, 1, 'a', 'c'));
        await repos.comments.add(aComment(group.id, 2, 'a', 'b'));
        const counts = await repos.comments.countsByGroup(group.id, new Set(['b']));
        expect(counts.get('1/a')).toBe(1);
        expect(counts.has('2/a')).toBe(false);
      });

      it('should find and delete one comment', async () => {
        const group = aGroup();
        const comment = aComment(group.id, 1, 'a', 'b');
        await repos.comments.add(comment);
        expect((await repos.comments.get(group.id, comment.id))?.text).toBe('Nice!');
        await repos.comments.delete(group.id, comment.id);
        expect(await repos.comments.get(group.id, comment.id)).toBeUndefined();
      });

      it('should change the text of one comment and mark when', async () => {
        const group = aGroup();
        const comment = aComment(group.id, 1, 'a', 'b');
        await repos.comments.add(comment);
        const editedAt = new Date('2026-12-03T10:00:00Z');
        expect(await repos.comments.updateText(group.id, comment.id, 'Changed', editedAt)).toBe(true);
        const found = await repos.comments.get(group.id, comment.id);
        expect(found?.text).toBe('Changed');
        expect(found?.editedAt).toEqual(editedAt);
        expect(found?.createdAt).toEqual(comment.createdAt);
      });

      it('should say a comment is gone instead of failing when its text is changed', async () => {
        const group = aGroup();
        expect(await repos.comments.updateText(group.id, 'missing', 'x', new Date())).toBe(false);
      });

      it('should delete the comments under one photo only', async () => {
        const group = aGroup();
        await repos.comments.add(aComment(group.id, 1, 'a', 'b'));
        await repos.comments.add(aComment(group.id, 1, 'x', 'b'));
        await repos.comments.add(aComment(group.id, 2, 'a', 'b'));
        await repos.comments.deleteForPhoto(group.id, 1, 'a');
        const counts = await repos.comments.countsByGroup(group.id);
        expect([...counts.keys()].sort()).toEqual(['1/x', '2/a']);
      });

      it('should delete more than 500 comments of a member in one call', async () => {
        const group = aGroup();
        for (let i = 0; i < 520; i++) {
          await repos.comments.add(aComment(group.id, i % 31, 'busy', `w${i % 17}`));
        }
        await repos.comments.add(aComment(group.id, 0, 'other', 'w1'));
        await repos.comments.deleteInvolving(group.id, 'busy');
        const counts = await repos.comments.countsByGroup(group.id);
        expect([...counts.keys()]).toEqual(['0/other']);
      });

      it('should delete the comments a member wrote and received', async () => {
        const group = aGroup();
        await repos.comments.add(aComment(group.id, 1, 'a', 'b'));
        await repos.comments.add(aComment(group.id, 1, 'b', 'c'));
        await repos.comments.add(aComment(group.id, 1, 'c', 'd'));
        await repos.comments.deleteInvolving(group.id, 'b');
        const counts = await repos.comments.countsByGroup(group.id);
        expect([...counts.keys()]).toEqual(['1/c']);
      });
    });

    describe('notifications', () => {
      it('should add an entry once and refuse the same id again', async () => {
        const group = aGroup();
        expect(await repos.notifications.addOnce(aNotification(group.id, 'a', 'k1'))).toBe(true);
        expect(await repos.notifications.addOnce(aNotification(group.id, 'a', 'k1', { kind: 'reminder' }))).toBe(false);
        expect((await repos.notifications.get(group.id, 'a_k1'))?.kind).toBe('day_opened');
      });

      it('should stamp a push without losing a read that happened meanwhile', async () => {
        const group = aGroup();
        await repos.notifications.put(aNotification(group.id, 'a', 'k1'));
        await repos.notifications.markRead(group.id, 'a', undefined, new Date('2026-12-03T00:00:00Z'));
        const at = new Date('2026-12-03T01:00:00Z');
        await repos.notifications.markPushed(group.id, 'a_k1', at);
        const entry = await repos.notifications.get(group.id, 'a_k1');
        expect(entry?.pushedAt).toEqual(at);
        expect(entry?.readAt).toEqual(new Date('2026-12-03T00:00:00Z'));
        await expect(repos.notifications.markPushed(group.id, 'a_gone', at)).resolves.toBeUndefined();
      });

      it('should replace an entry with put', async () => {
        const group = aGroup();
        await repos.notifications.put(aNotification(group.id, 'a', 'k1', { kind: 'likes', count: 1 }));
        await repos.notifications.put(aNotification(group.id, 'a', 'k1', { kind: 'likes', count: 3 }));
        expect((await repos.notifications.get(group.id, 'a_k1'))?.count).toBe(3);
      });

      it('should list only the addressee’s entries, newest first, up to the limit', async () => {
        const group = aGroup();
        const at = (minute: number) => new Date(Date.UTC(2026, 11, 2, 9, minute));
        await repos.notifications.put(aNotification(group.id, 'a', 'old', { createdAt: at(1) }));
        await repos.notifications.put(aNotification(group.id, 'a', 'new', { createdAt: at(3) }));
        await repos.notifications.put(aNotification(group.id, 'a', 'mid', { createdAt: at(2) }));
        await repos.notifications.put(aNotification(group.id, 'b', 'other', { createdAt: at(4) }));
        await repos.notifications.put(aNotification(aGroup().id, 'a', 'elsewhere', { createdAt: at(5) }));
        expect((await repos.notifications.list(group.id, 'a', 10)).map((n) => n.id)).toEqual([
          'a_new',
          'a_mid',
          'a_old',
        ]);
        expect((await repos.notifications.list(group.id, 'a', 2)).map((n) => n.id)).toEqual(['a_new', 'a_mid']);
      });

      it('should mark given entries or all of them read and count the changes', async () => {
        const group = aGroup();
        await repos.notifications.put(aNotification(group.id, 'a', 'k1'));
        await repos.notifications.put(aNotification(group.id, 'a', 'k2'));
        await repos.notifications.put(aNotification(group.id, 'b', 'k1'));
        const at = new Date('2026-12-03T00:00:00Z');
        expect(await repos.notifications.markRead(group.id, 'a', ['a_k1', 'b_k1'], at)).toBe(1);
        expect(await repos.notifications.markRead(group.id, 'a', undefined, at)).toBe(1);
        expect((await repos.notifications.get(group.id, 'a_k2'))?.readAt).toEqual(at);
        expect((await repos.notifications.get(group.id, 'b_k1'))?.readAt).toBeUndefined();
      });

      it('should keep only the newest entries when trimmed', async () => {
        const group = aGroup();
        for (let i = 0; i < 5; i++) {
          await repos.notifications.put(
            aNotification(group.id, 'a', `k${i}`, { createdAt: new Date(Date.UTC(2026, 11, 2, 9, i)) }),
          );
        }
        await repos.notifications.trim(group.id, 'a', 3);
        expect((await repos.notifications.list(group.id, 'a', 10)).map((n) => n.id)).toEqual(['a_k4', 'a_k3', 'a_k2']);
      });

      it('should delete entries addressed to or caused by a member', async () => {
        const group = aGroup();
        await repos.notifications.put(aNotification(group.id, 'a', 'k1'));
        await repos.notifications.put(aNotification(group.id, 'b', 'k1', { actorMemberId: 'a' }));
        await repos.notifications.put(aNotification(group.id, 'c', 'k1', { actorMemberId: 'd' }));
        await repos.notifications.deleteInvolving(group.id, 'a');
        expect(await repos.notifications.list(group.id, 'a', 10)).toEqual([]);
        expect(await repos.notifications.list(group.id, 'b', 10)).toEqual([]);
        expect(await repos.notifications.list(group.id, 'c', 10)).toHaveLength(1);
      });
    });

    describe('likes', () => {
      it('should keep one like per liker and photo', async () => {
        const group = aGroup();
        expect(await repos.likes.add(aLike(group.id, 1, 'a', 'b'))).toBe(true);
        expect(await repos.likes.add(aLike(group.id, 1, 'a', 'b'))).toBe(false);
        expect(await repos.likes.add(aLike(group.id, 1, 'a', 'c'))).toBe(true);
        expect(await repos.likes.add(aLike(group.id, 2, 'a', 'b'))).toBe(true);
        expect(await repos.likes.listByGroup(group.id)).toHaveLength(3);
      });

      it('should remove a like and say whether there was one', async () => {
        const group = aGroup();
        await repos.likes.add(aLike(group.id, 1, 'a', 'b'));
        expect(await repos.likes.remove(group.id, 1, 'a', 'b')).toBe(true);
        expect(await repos.likes.remove(group.id, 1, 'a', 'b')).toBe(false);
        expect(await repos.likes.listByGroup(group.id)).toEqual([]);
      });

      it('should list only the likes of the asked group', async () => {
        const group = aGroup();
        const other = aGroup();
        await repos.likes.add(aLike(group.id, 1, 'a', 'b'));
        await repos.likes.add(aLike(other.id, 1, 'a', 'b'));
        expect((await repos.likes.listByGroup(group.id)).map((l) => l.groupId)).toEqual([group.id]);
      });

      it('should delete the likes under one photo only', async () => {
        const group = aGroup();
        await repos.likes.add(aLike(group.id, 1, 'a', 'b'));
        await repos.likes.add(aLike(group.id, 1, 'a', 'c'));
        await repos.likes.add(aLike(group.id, 1, 'x', 'b'));
        await repos.likes.add(aLike(group.id, 2, 'a', 'b'));
        await repos.likes.deleteForPhoto(group.id, 1, 'a');
        const left = await repos.likes.listByGroup(group.id);
        expect(left.map((l) => `${l.dayIndex}:${l.authorMemberId}:${l.likerMemberId}`).sort()).toEqual([
          '1:x:b',
          '2:a:b',
        ]);
      });

      it('should list the likes of one day only', async () => {
        const group = aGroup();
        await repos.likes.add(aLike(group.id, 1, 'a', 'b'));
        await repos.likes.add(aLike(group.id, 1, 'x', 'b'));
        await repos.likes.add(aLike(group.id, 2, 'a', 'b'));
        await repos.likes.add(aLike(aGroup().id, 1, 'a', 'b'));
        const day = await repos.likes.listByDay(group.id, 1);
        expect(day.map((l) => `${l.dayIndex}:${l.authorMemberId}`).sort()).toEqual(['1:a', '1:x']);
      });

      it('should delete more than 500 likes of a member in one call', async () => {
        const group = aGroup();
        for (let day = 0; day < 31; day++) {
          for (let liker = 0; liker < 17; liker++) {
            await repos.likes.add(aLike(group.id, day, 'busy', `l${liker}`));
          }
        }
        await repos.likes.add(aLike(group.id, 0, 'other', 'l1'));
        await repos.likes.deleteInvolving(group.id, 'busy');
        const left = await repos.likes.listByGroup(group.id);
        expect(left.map((l) => l.authorMemberId)).toEqual(['other']);
      });

      it('should delete the likes a member gave and received', async () => {
        const group = aGroup();
        await repos.likes.add(aLike(group.id, 1, 'a', 'b'));
        await repos.likes.add(aLike(group.id, 1, 'b', 'c'));
        await repos.likes.add(aLike(group.id, 1, 'c', 'd'));
        await repos.likes.deleteInvolving(group.id, 'b');
        const left = await repos.likes.listByGroup(group.id);
        expect(left.map((l) => `${l.authorMemberId}:${l.likerMemberId}`)).toEqual(['c:d']);
      });
    });

    describe('personal invites', () => {
      it('should keep the invites of a group and use each one once', async () => {
        const group = aGroup();
        await repos.groups.create(group);
        await repos.groups.addPersonalInvites(group.id, [
          { codeHash: 'h1', name: 'Olena', createdAt: new Date(1000) },
          { codeHash: 'h2', name: 'Ihor', createdAt: new Date(1000) },
        ]);

        expect((await repos.groups.getPersonalInvite(group.id, 'h1'))?.name).toBe('Olena');
        expect(await repos.groups.getPersonalInvite(group.id, 'nope')).toBeUndefined();
        const results = await Promise.all([
          repos.groups.usePersonalInvite(group.id, 'h1', 'm1'),
          repos.groups.usePersonalInvite(group.id, 'h1', 'm2'),
        ]);
        expect(results.filter(Boolean)).toHaveLength(1);
        const listed = await repos.groups.listPersonalInvites(group.id);
        expect(listed.map((i) => [i.name, i.usedBy !== undefined]).sort()).toEqual([
          ['Ihor', false],
          ['Olena', true],
        ]);
      });

      it("should forget the invite a member joined with, and the group's invites with the group", async () => {
        const group = aGroup();
        await repos.groups.create(group);
        await repos.groups.addPersonalInvites(group.id, [
          { codeHash: 'h1', name: 'Olena', createdAt: new Date(1000) },
          { codeHash: 'h2', name: 'Ihor', createdAt: new Date(1000) },
        ]);
        await repos.groups.usePersonalInvite(group.id, 'h1', 'm1');

        await repos.groups.forgetPersonalInvitesOf(group.id, 'm1');
        expect((await repos.groups.listPersonalInvites(group.id)).map((i) => i.name)).toEqual(['Ihor']);

        await repos.groups.delete(group.id);
        expect(await repos.groups.listPersonalInvites(group.id)).toEqual([]);
      });
    });

    describe('santa', () => {
      const entry = (groupId: string, memberId: string, overrides: Partial<SantaEntry> = {}): SantaEntry => ({
        groupId,
        memberId,
        wishlist: `wish of ${memberId}`,
        joinedAt: new Date('2026-12-01T10:00:00Z'),
        hints: [],
        ...overrides,
      });
      const santaGroup = async () => {
        const group = aGroup({ santa: { drawAt: new Date('2026-12-05T10:00:00Z') } });
        await repos.groups.create(group);
        return group;
      };

      it('should keep one entry per member and list a group only', async () => {
        const group = await santaGroup();
        await repos.santa.put(entry(group.id, 'a'));
        await repos.santa.put(entry(group.id, 'a', { wishlist: 'books' }));
        await repos.santa.put(entry(group.id, 'b'));
        await repos.santa.put(entry(aGroup().id, 'c'));

        expect((await repos.santa.get(group.id, 'a'))?.wishlist).toBe('books');
        expect((await repos.santa.list(group.id)).map((e) => e.memberId).sort()).toEqual(['a', 'b']);
      });

      it('should delete one entry and then all of a group', async () => {
        const group = await santaGroup();
        await repos.santa.put(entry(group.id, 'a'));
        await repos.santa.put(entry(group.id, 'b'));

        await repos.santa.delete(group.id, 'a');
        expect(await repos.santa.get(group.id, 'a')).toBeUndefined();
        await repos.santa.deleteAll(group.id);
        expect(await repos.santa.list(group.id)).toEqual([]);
      });

      it('should change an entry atomically, so two hints at once cannot both pass the limit', async () => {
        const group = await santaGroup();
        await repos.santa.put(entry(group.id, 'a', { receiverMemberId: 'b', hints: [{ text: '1', at: new Date(1) }] }));
        const addHint = () =>
          repos.santa.change(group.id, 'a', (current) => {
            if (!current || current.hints.length >= 2) {
              throw new Error('hints_used');
            }
            return { ...current, hints: [...current.hints, { text: 'more', at: new Date(2) }] };
          });
        const results = await Promise.allSettled([addHint(), addHint()]);
        expect(results.filter((r) => r.status === 'fulfilled')).toHaveLength(1);
        expect((await repos.santa.get(group.id, 'a'))?.hints).toHaveLength(2);
      });

      it('should keep a receiver written by the draw when the wishlist changes after it', async () => {
        const group = await santaGroup();
        for (const id of ['a', 'b', 'c']) {
          await repos.santa.put(entry(group.id, id));
        }
        await repos.santa.assign(
          group.id,
          new Map([
            ['a', 'b'],
            ['b', 'c'],
            ['c', 'a'],
          ]),
          new Date(3),
        );
        await repos.santa.change(group.id, 'a', (current, drawnAt) => {
          expect(drawnAt).toEqual(new Date(3));
          return current && { ...current, wishlist: 'new wish' };
        });
        expect(await repos.santa.get(group.id, 'a')).toMatchObject({ wishlist: 'new wish', receiverMemberId: 'b' });
        await repos.santa.change(group.id, 'a', () => null);
        expect(await repos.santa.get(group.id, 'a')).toBeUndefined();
      });

      it('should change the settings without losing a draw that landed meanwhile', async () => {
        const group = await santaGroup();
        for (const id of ['a', 'b', 'c']) {
          await repos.santa.put(entry(group.id, id));
        }
        await repos.santa.assign(
          group.id,
          new Map([
            ['a', 'b'],
            ['b', 'c'],
            ['c', 'a'],
          ]),
          new Date(3),
        );
        const changed = await repos.groups.changeSanta(group.id, (current) => current && { ...current, budget: '500' });
        expect(changed).toBe(true);
        expect((await repos.groups.get(group.id))?.santa).toMatchObject({ budget: '500', drawnAt: new Date(3) });
        expect(await repos.groups.changeSanta(group.id, () => undefined)).toBe(false);
      });

      it('should draw once: the pairs and the draw time land together', async () => {
        const group = await santaGroup();
        for (const id of ['a', 'b', 'c']) {
          await repos.santa.put(entry(group.id, id));
        }
        const at = new Date('2026-12-05T10:00:00Z');
        const first = new Map([
          ['a', 'b'],
          ['b', 'c'],
          ['c', 'a'],
        ]);
        const second = new Map([
          ['a', 'c'],
          ['c', 'b'],
          ['b', 'a'],
        ]);

        const results = await Promise.all([
          repos.santa.assign(group.id, first, at),
          repos.santa.assign(group.id, second, at),
        ]);

        expect(results.filter(Boolean)).toHaveLength(1);
        const won = results[0] ? first : second;
        for (const [giver, receiver] of won) {
          expect((await repos.santa.get(group.id, giver))?.receiverMemberId).toBe(receiver);
        }
        expect((await repos.groups.get(group.id))?.santa?.drawnAt).toEqual(at);
      });

      it('should not draw when a giver left meanwhile', async () => {
        const group = await santaGroup();
        await repos.santa.put(entry(group.id, 'a'));
        await repos.santa.put(entry(group.id, 'b'));

        const drawn = await repos.santa.assign(
          group.id,
          new Map([
            ['a', 'b'],
            ['b', 'x'],
            ['x', 'a'],
          ]),
          new Date(),
        );

        expect(drawn).toBe(false);
        expect((await repos.santa.get(group.id, 'a'))?.receiverMemberId).toBeUndefined();
        expect((await repos.groups.get(group.id))?.santa?.drawnAt).toBeUndefined();
      });
    });

    describe('complaints', () => {
      it('should count one complaint per complainer and photo', async () => {
        const group = aGroup();
        expect(await repos.complaints.add(aComplaint(group.id, 1, 'a', 'c1'))).toBe(true);
        expect(await repos.complaints.add(aComplaint(group.id, 1, 'a', 'c1'))).toBe(false);
        expect(await repos.complaints.add(aComplaint(group.id, 1, 'a', 'c2'))).toBe(true);
        expect(await repos.complaints.openCount(group.id, 1, 'a')).toBe(2);
        expect(await repos.complaints.openCount(group.id, 1, 'other')).toBe(0);
        expect(await repos.complaints.listOpen(group.id)).toHaveLength(2);
      });

      it('should reopen a resolved complaint when the same person complains again', async () => {
        const group = aGroup();
        await repos.complaints.add(aComplaint(group.id, 1, 'a', 'c1'));
        await repos.complaints.resolve(group.id, 1, 'a', new Date('2026-12-03T00:00:00Z'));
        expect(await repos.complaints.openCount(group.id, 1, 'a')).toBe(0);
        expect(await repos.complaints.add(aComplaint(group.id, 1, 'a', 'c1'))).toBe(true);
        expect(await repos.complaints.openCount(group.id, 1, 'a')).toBe(1);
        expect(await repos.complaints.add(aComplaint(group.id, 1, 'a', 'c1'))).toBe(false);
      });

      it('should resolve open complaints of one photo only', async () => {
        const group = aGroup();
        await repos.complaints.add(aComplaint(group.id, 1, 'a', 'c1'));
        await repos.complaints.add(aComplaint(group.id, 1, 'b', 'c1'));
        const resolved = await repos.complaints.resolve(group.id, 1, 'a', new Date('2026-12-03T00:00:00Z'));
        expect(resolved).toBe(1);
        expect((await repos.complaints.listOpen(group.id)).map((c) => c.authorMemberId)).toEqual(['b']);
        expect(await repos.complaints.openCount(group.id, 1, 'a')).toBe(0);
      });

      it('should delete complaints filed by or against a member', async () => {
        const group = aGroup();
        await repos.complaints.add(aComplaint(group.id, 1, 'a', 'c1'));
        await repos.complaints.add(aComplaint(group.id, 2, 'c1', 'x'));
        await repos.complaints.add(aComplaint(group.id, 1, 'b', 'y'));
        await repos.complaints.deleteInvolving(group.id, 'c1');
        expect((await repos.complaints.listOpen(group.id)).map((c) => c.authorMemberId)).toEqual(['b']);
      });
    });

    describe('reports', () => {
      it('should keep one open report per reporter and target', async () => {
        const group = aGroup();
        expect(await repos.reports.add(aCommentReport(group.id, 'k1', 'w', 'r1'))).toBe(true);
        expect(await repos.reports.add(aCommentReport(group.id, 'k1', 'w', 'r1'))).toBe(false);
        expect(await repos.reports.add(aCommentReport(group.id, 'k1', 'w', 'r2'))).toBe(true);
        expect(await repos.reports.add(aBlockReport(group.id, 'w', 'r1'))).toBe(true);
        expect(await repos.reports.listOpen(group.id)).toHaveLength(3);
        expect(await repos.reports.listOpen(aGroup().id)).toHaveLength(0);
      });

      it('should close the reports of one comment only', async () => {
        const group = aGroup();
        await repos.reports.add(aCommentReport(group.id, 'k1', 'w', 'r1'));
        await repos.reports.add(aCommentReport(group.id, 'k2', 'w', 'r1'));
        await repos.reports.add(aBlockReport(group.id, 'w', 'r1'));
        expect(await repos.reports.resolveComment(group.id, 'k1', new Date('2026-12-04T09:00:00Z'))).toBe(1);
        const open = await repos.reports.listOpen(group.id);
        expect(open.map((r) => r.commentId ?? r.target).sort()).toEqual(['k2', 'member']);
      });

      it('should close the block reports against one member only', async () => {
        const group = aGroup();
        await repos.reports.add(aBlockReport(group.id, 'w', 'r1'));
        await repos.reports.add(aBlockReport(group.id, 'w', 'r2'));
        await repos.reports.add(aBlockReport(group.id, 'x', 'r1'));
        await repos.reports.add(aCommentReport(group.id, 'k1', 'w', 'r1'));
        expect(await repos.reports.resolveMember(group.id, 'w', new Date('2026-12-04T09:00:00Z'))).toBe(2);
        const open = await repos.reports.listOpen(group.id);
        expect(open.map((r) => `${r.target}:${r.targetMemberId}`).sort()).toEqual(['comment:w', 'member:x']);
      });

      it('should reopen a closed report when the same person reports again', async () => {
        const group = aGroup();
        await repos.reports.add(aBlockReport(group.id, 'w', 'r1'));
        await repos.reports.resolveMember(group.id, 'w', new Date('2026-12-04T09:00:00Z'));
        expect(await repos.reports.add(aBlockReport(group.id, 'w', 'r1'))).toBe(true);
        expect(await repos.reports.listOpen(group.id)).toHaveLength(1);
      });

      it('should delete reports filed by or against a member', async () => {
        const group = aGroup();
        await repos.reports.add(aBlockReport(group.id, 'a', 'b'));
        await repos.reports.add(aCommentReport(group.id, 'k1', 'c', 'a'));
        await repos.reports.add(aBlockReport(group.id, 'x', 'y'));
        await repos.reports.deleteInvolving(group.id, 'a');
        expect((await repos.reports.listOpen(group.id)).map((r) => r.targetMemberId)).toEqual(['x']);
      });
    });

    it('should mark a day revealed once under concurrency', async () => {
      const group = aGroup();
      await repos.cells.replaceAll(group.id, [aCell(group.id, 0, { state: 'open' })]);
      const at = new Date('2026-12-03T07:00:00Z');
      const results = await Promise.all(Array.from({ length: 5 }, () => repos.cells.markRevealed(group.id, 0, at)));
      expect(results.filter(Boolean)).toHaveLength(1);
      expect((await repos.cells.get(group.id, 0))?.revealedAt).toEqual(at);
      expect(await repos.cells.markRevealed(group.id, 7, at)).toBe(false);
    });

    describe('cells', () => {
      it('should list the cells of a group in day order', async () => {
        const group = aGroup();
        await repos.cells.replaceAll(group.id, [aCell(group.id, 2), aCell(group.id, 0), aCell(group.id, 1)]);
        const days = (await repos.cells.list(group.id)).map((cell) => cell.dayIndex);
        expect(days).toEqual([0, 1, 2]);
      });

      it('should replace all cells of a group and leave other groups alone', async () => {
        const group = aGroup();
        const other = aGroup();
        await repos.cells.replaceAll(group.id, [aCell(group.id, 0), aCell(group.id, 1), aCell(group.id, 2)]);
        await repos.cells.replaceAll(other.id, [aCell(other.id, 0)]);
        await repos.cells.replaceAll(group.id, [aCell(group.id, 0, { task: { kind: 'catalog', taskId: 'new' } })]);
        const cells = await repos.cells.list(group.id);
        expect(cells).toHaveLength(1);
        expect(cells[0].task).toEqual({ kind: 'catalog', taskId: 'new' });
        expect(await repos.cells.list(other.id)).toHaveLength(1);
      });

      it('should round-trip dates, custom tasks and a spin', async () => {
        const group = aGroup();
        const cell = aCell(group.id, 0, {
          task: { kind: 'custom', title: { uk: 'Моє' }, description: { uk: 'Опис', en: 'Text' } },
          state: 'open',
          openedAt: new Date(Date.UTC(2026, 11, 1, 7, 0, 1)),
          pickerMemberId: 'm1',
          pickDeadlineAt: new Date(Date.UTC(2026, 11, 1, 10)),
          spin: {
            startAt: new Date(Date.UTC(2026, 11, 1, 7, 0, 2)),
            durationMs: 5000,
            doors: [3, 1, 2],
            winnerIndex: 1,
            by: 'game',
          },
        });
        await repos.cells.replaceAll(group.id, [cell]);
        expect(await repos.cells.get(group.id, 0)).toEqual(cell);
      });

      it('should return undefined for an unknown day', async () => {
        expect(await repos.cells.get('nope', 0)).toBeUndefined();
      });

      it('should not change a cell whose state differs from the expected one', async () => {
        const group = aGroup();
        await repos.cells.replaceAll(group.id, [aCell(group.id, 0)]);
        expect(await repos.cells.transition(group.id, 0, 'picking', { state: 'open' })).toBe(false);
        expect((await repos.cells.get(group.id, 0))?.state).toBe('closed');
      });

      describe('castVote', () => {
        const deadlineAt = new Date(Date.UTC(2026, 11, 1, 8));
        const before = new Date(Date.UTC(2026, 11, 1, 7));
        const voting = (groupId: string) =>
          aCell(groupId, 0, { state: 'voting', vote: { options: [0, 3, 5], deadlineAt, ballots: {} } });

        it('should keep every ballot of parallel voters and let a voter change their mind', async () => {
          const group = aGroup();
          await repos.cells.replaceAll(group.id, [voting(group.id)]);
          const voters = Array.from({ length: 8 }, (_, index) => `m${index}`);
          const results = await Promise.all(
            voters.map((memberId, index) => repos.cells.castVote(group.id, 0, memberId, index % 3, before)),
          );
          expect(results.every((result) => result === 'cast')).toBe(true);
          expect(await repos.cells.castVote(group.id, 0, 'm0', 2, before)).toBe('cast');
          const ballots = (await repos.cells.get(group.id, 0))?.vote?.ballots ?? {};
          expect(Object.keys(ballots).sort()).toEqual(voters);
          expect(ballots.m0).toBe(2);
        }, 30_000);

        it('should refuse a ballot after the deadline or once the day is no longer voting', async () => {
          const group = aGroup();
          await repos.cells.replaceAll(group.id, [voting(group.id), aCell(group.id, 1)]);
          expect(await repos.cells.castVote(group.id, 0, 'm1', 0, deadlineAt)).toBe('closed');
          expect(await repos.cells.castVote(group.id, 1, 'm1', 0, before)).toBe('closed');
          expect((await repos.cells.get(group.id, 0))?.vote?.ballots).toEqual({});
        });
      });

      it('should let one of two parallel picks win when the field must still be empty', async () => {
        const group = aGroup();
        await repos.cells.replaceAll(group.id, [{ ...aCell(group.id, 0), state: 'picking' }]);
        const results = await Promise.all(
          ['m1', 'm2'].map((pickerMemberId) =>
            repos.cells.transition(group.id, 0, 'picking', { pickerMemberId }, { absent: 'pickerMemberId' }),
          ),
        );
        expect(results.filter(Boolean)).toHaveLength(1);
        expect(
          await repos.cells.transition(group.id, 0, 'picking', { pickerMemberId: 'm3' }, { absent: 'pickerMemberId' }),
        ).toBe(false);
      });

      it('should let exactly one of ten parallel transitions win', async () => {
        const group = aGroup();
        await repos.cells.replaceAll(group.id, [aCell(group.id, 0)]);
        const results = await Promise.all(
          Array.from({ length: 10 }, () =>
            repos.cells.transition(group.id, 0, 'closed', { state: 'open', openedAt: new Date() }),
          ),
        );
        expect(results.filter(Boolean)).toHaveLength(1);
      });

      describe('openBySpin', () => {
        const spinPatch = (extra: object = {}) => ({
          state: 'open' as const,
          openedAt: new Date(Date.UTC(2026, 11, 1, 7)),
          spin: {
            startAt: new Date(Date.UTC(2026, 11, 1, 7)),
            durationMs: 5000,
            doors: [0, 2],
            winnerIndex: 1,
            by: 'game' as const,
          },
          ...extra,
        });

        it('should open the day and swap the tasks of the day and the winning door in one step', async () => {
          const group = aGroup();
          await repos.cells.replaceAll(group.id, [
            aCell(group.id, 0, { state: 'picking' }),
            aCell(group.id, 1),
            aCell(group.id, 2),
          ]);
          expect(await repos.cells.openBySpin(group.id, 0, 'picking', 2, spinPatch())).toBe('won');
          const [today, middle, winner] = await repos.cells.list(group.id);
          expect(today.state).toBe('open');
          expect(today.task).toEqual({ kind: 'catalog', taskId: 'task-2' });
          expect(middle.task).toEqual({ kind: 'catalog', taskId: 'task-1' });
          expect(winner.task).toEqual({ kind: 'catalog', taskId: 'task-0' });
          expect(winner.state).toBe('closed');
        });

        it('should keep the task when the day itself is the winning door', async () => {
          const group = aGroup();
          await repos.cells.replaceAll(group.id, [aCell(group.id, 0, { state: 'picking' }), aCell(group.id, 1)]);
          expect(await repos.cells.openBySpin(group.id, 0, 'picking', 0, spinPatch())).toBe('won');
          expect((await repos.cells.get(group.id, 0))?.task).toEqual({ kind: 'catalog', taskId: 'task-0' });
        });

        it('should lose when the day is no longer in the expected state, changing nothing', async () => {
          const group = aGroup();
          await repos.cells.replaceAll(group.id, [aCell(group.id, 0, { state: 'open' }), aCell(group.id, 1)]);
          expect(await repos.cells.openBySpin(group.id, 0, 'picking', 1, spinPatch())).toBe('lost');
          expect((await repos.cells.get(group.id, 1))?.task).toEqual({ kind: 'catalog', taskId: 'task-1' });
        });

        it('should ask for a new wheel when the winning door has opened meanwhile, changing nothing', async () => {
          const group = aGroup();
          await repos.cells.replaceAll(group.id, [
            aCell(group.id, 0, { state: 'picking' }),
            aCell(group.id, 1, { state: 'open' }),
          ]);
          expect(await repos.cells.openBySpin(group.id, 0, 'picking', 1, spinPatch())).toBe('retry');
          expect((await repos.cells.get(group.id, 0))?.state).toBe('picking');
          expect((await repos.cells.get(group.id, 1))?.task).toEqual({ kind: 'catalog', taskId: 'task-1' });
        });

        it('should never duplicate or lose a task when spins race for the same winning door', async () => {
          const group = aGroup();
          await repos.cells.replaceAll(group.id, [
            aCell(group.id, 0, { state: 'picking' }),
            aCell(group.id, 1, { state: 'picking' }),
            aCell(group.id, 2),
          ]);
          const results = await Promise.all([
            repos.cells.openBySpin(group.id, 0, 'picking', 2, spinPatch()),
            repos.cells.openBySpin(group.id, 1, 'picking', 2, spinPatch()),
          ]);
          // The winning door stays closed after a swap, so both may win; what must hold is that no task is lost or doubled.
          expect(results).toEqual(['won', 'won']);
          const ids = (await repos.cells.list(group.id)).map((cell) =>
            cell.task.kind === 'catalog' ? cell.task.taskId : '',
          );
          expect([...ids].sort()).toEqual(['task-0', 'task-1', 'task-2']);
        });
      });

      it('should clear a field patched with undefined', async () => {
        const group = aGroup();
        await repos.cells.replaceAll(group.id, [aCell(group.id, 0, { state: 'picking', pickerMemberId: 'm1' })]);
        await repos.cells.transition(group.id, 0, 'picking', { state: 'open', pickerMemberId: undefined });
        expect((await repos.cells.get(group.id, 0))?.pickerMemberId).toBeUndefined();
      });

      it('should swap the tasks of two days, and only when the guard allows it', async () => {
        const group = aGroup();
        await repos.cells.replaceAll(group.id, [aCell(group.id, 0), aCell(group.id, 1)]);
        expect(await repos.cells.swapTasks(group.id, 0, 1, () => false)).toBe(false);
        expect((await repos.cells.get(group.id, 0))?.task).toEqual({ kind: 'catalog', taskId: 'task-0' });
        expect(await repos.cells.swapTasks(group.id, 0, 1, () => true)).toBe(true);
        expect((await repos.cells.get(group.id, 0))?.task).toEqual({ kind: 'catalog', taskId: 'task-1' });
        expect((await repos.cells.get(group.id, 1))?.task).toEqual({ kind: 'catalog', taskId: 'task-0' });
      });

      it('should change the group status only from the expected one, once under concurrency', async () => {
        const group = aGroup();
        await repos.groups.create(group);
        expect(await repos.groups.setStatus(group.id, 'active', 'finished')).toBe(false);
        expect(await repos.groups.setStatus(group.id, 'draft', 'active')).toBe(true);
        expect((await repos.groups.get(group.id))?.status).toBe('active');
        const results = await Promise.all(
          Array.from({ length: 5 }, () => repos.groups.setStatus(group.id, 'active', 'finished')),
        );
        expect(results.filter(Boolean)).toHaveLength(1);
        expect((await repos.groups.get(group.id))?.status).toBe('finished');
      });

      it('should list only groups with a game in the asked statuses', async () => {
        const game = {
          startDate: '2026-12-01',
          days: 7,
          openTime: '09:00',
          mode: 'auto' as const,
          categories: ['home' as const],
        };
        const draft = aGroup({ game });
        const active = aGroup({ game, status: 'active' });
        const finished = aGroup({ game, status: 'finished' });
        const noGame = aGroup();
        for (const group of [draft, active, finished, noGame]) {
          await repos.groups.create(group);
        }
        const ids = (await repos.groups.listWithGame(['draft', 'active'])).map((group) => group.id);
        expect(ids).toEqual(expect.arrayContaining([draft.id, active.id]));
        expect(ids).not.toContain(finished.id);
        expect(ids).not.toContain(noGame.id);
      });

      it('should list only the groups of the asked owner', async () => {
        const mine = aGroup({ ownerUid: 'owner-list-1' });
        const alsoMine = aGroup({ ownerUid: 'owner-list-1' });
        const other = aGroup({ ownerUid: 'owner-list-2' });
        for (const group of [mine, alsoMine, other]) {
          await repos.groups.create(group);
        }
        const ids = (await repos.groups.listByOwner('owner-list-1')).map((group) => group.id);
        expect(ids.sort()).toEqual([mine.id, alsoMine.id].sort());
        expect(await repos.groups.listByOwner('owner-nobody')).toEqual([]);
      });

      it('should store and read the game settings of a group', async () => {
        const group = aGroup();
        await repos.groups.create(group);
        const game = {
          startDate: '2026-12-01',
          days: 14,
          openTime: '09:00',
          mode: 'roulette' as const,
          categories: ['home' as const, 'kids' as const],
        };
        await repos.groups.update(group.id, { game });
        expect((await repos.groups.get(group.id))?.game).toEqual(game);
      });
    });
  });
}
