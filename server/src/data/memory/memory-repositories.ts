import { JokerUse, SpendResult, jokerBalance, ledgerOf, nextJokerSpend } from '../jokers';
import {
  Cell,
  CellState,
  Comment,
  Notification,
  PersonalInvite,
  SantaEntry,
  SantaSettings,
  Complaint,
  Report,
  Like,
  Group,
  GroupStatus,
  Member,
  MemberSecrets,
  Organizer,
  Session,
  Submission,
  GameSummary,
  ChatWebhook,
} from '../models';
import { nextPinAttempt } from '../pin-attempts';
import { linkUsable } from '../telegram-link';
import {
  CellRepository,
  CommentRepository,
  NotificationRepository,
  SantaRepository,
  ComplaintRepository,
  ReportRepository,
  LikeRepository,
  GroupRepository,
  SubmissionRepository,
  MemberRepository,
  NameTakenError,
  AccountTakenError,
  TelegramTakenError,
  OrganizerRepository,
  PinAttempt,
  SessionRepository,
  nextGameSummaries,
} from '../repositories';

// structuredClone keeps callers from mutating stored state, like a real database would.
const copy = <T>(value: T): T => structuredClone(value);

class MemoryOrganizers implements OrganizerRepository {
  private readonly items = new Map<string, Organizer>();

  async upsert(organizer: Organizer): Promise<void> {
    this.items.set(organizer.uid, { ...this.items.get(organizer.uid), ...copy(organizer) });
  }

  async saveGameSummary(uid: string, summary: GameSummary): Promise<void> {
    const item = this.items.get(uid);
    if (item) {
      this.items.set(uid, { ...item, gameSummaries: nextGameSummaries(item.gameSummaries, copy(summary)) });
    }
  }

  async get(uid: string): Promise<Organizer | undefined> {
    const item = this.items.get(uid);
    return item && copy(item);
  }

  async delete(uid: string): Promise<void> {
    this.items.delete(uid);
  }
}

class MemorySessions implements SessionRepository {
  private readonly items = new Map<string, Session>();

  async create(session: Session): Promise<void> {
    this.items.set(session.id, copy(session));
  }

  async get(id: string): Promise<Session | undefined> {
    const item = this.items.get(id);
    return item && copy(item);
  }

  async update(id: string, patch: Partial<Omit<Session, 'id'>>): Promise<void> {
    const item = this.items.get(id);
    if (item) {
      this.items.set(id, { ...item, ...copy(patch) });
    }
  }

  async rotateRefresh(id: string, expectedHash: string, nextHash: string): Promise<boolean> {
    const item = this.items.get(id);
    if (!item || item.revokedAt || item.refreshTokenHash !== expectedHash) {
      return false;
    }
    this.items.set(id, { ...item, refreshTokenHash: nextHash });
    return true;
  }

  async revokeAllFor(subjectId: string, at: Date): Promise<void> {
    for (const [id, session] of this.items) {
      if (session.subject.id === subjectId && !session.revokedAt) {
        this.items.set(id, { ...session, revokedAt: new Date(at) });
      }
    }
  }

  async deleteAllFor(subjectId: string): Promise<void> {
    for (const [id, session] of this.items) {
      if (session.subject.id === subjectId) {
        this.items.delete(id);
      }
    }
  }
}

class MemoryGroups implements GroupRepository {
  private readonly items = new Map<string, Group>();

  private readonly personal = new Map<string, PersonalInvite>();

  async addPersonalInvites(groupId: string, invites: PersonalInvite[]): Promise<void> {
    for (const invite of invites) {
      this.personal.set(`${groupId}/${invite.codeHash}`, copy(invite));
    }
  }

  async getPersonalInvite(groupId: string, codeHash: string): Promise<PersonalInvite | undefined> {
    const found = this.personal.get(`${groupId}/${codeHash}`);
    return found && copy(found);
  }

  // No await between read and write, so this is atomic on the event loop.
  async usePersonalInvite(groupId: string, codeHash: string, memberId: string): Promise<boolean> {
    const key = `${groupId}/${codeHash}`;
    const found = this.personal.get(key);
    if (!found || found.usedBy) {
      return false;
    }
    this.personal.set(key, { ...found, usedBy: memberId });
    return true;
  }

  async forgetPersonalInvitesOf(groupId: string, memberId: string): Promise<void> {
    for (const [key, invite] of this.personal) {
      if (key.startsWith(`${groupId}/`) && invite.usedBy === memberId) {
        this.personal.delete(key);
      }
    }
  }

  async listPersonalInvites(groupId: string): Promise<PersonalInvite[]> {
    return [...this.personal].filter(([key]) => key.startsWith(`${groupId}/`)).map(([, invite]) => copy(invite));
  }

  /** The group's Santa settings, read synchronously for the atomic Santa writes. */
  santaOf(id: string): SantaSettings | undefined {
    const santa = this.items.get(id)?.santa;
    return santa && copy(santa);
  }

  async changeSanta(
    id: string,
    mutate: (current: SantaSettings | undefined) => SantaSettings | undefined,
  ): Promise<boolean> {
    const item = this.items.get(id);
    const next = item && mutate(this.santaOf(id));
    if (!item || next === undefined) {
      return false;
    }
    this.items.set(id, { ...item, santa: copy(next) });
    return true;
  }

  /** Marks the group's Santa drawn; synchronous so a caller can make it atomic with its own writes. */
  claimSantaDraw(id: string, at: Date): boolean {
    const item = this.items.get(id);
    if (!item?.santa || item.santa.drawnAt) {
      return false;
    }
    this.items.set(id, { ...item, santa: { ...item.santa, drawnAt: at } });
    return true;
  }

  async create(group: Group): Promise<void> {
    this.items.set(group.id, copy(group));
  }

  async get(id: string): Promise<Group | undefined> {
    const item = this.items.get(id);
    return item && copy(item);
  }

  async update(id: string, patch: Partial<Omit<Group, 'id'>>): Promise<void> {
    const item = this.items.get(id);
    if (item) {
      this.items.set(id, { ...item, ...copy(patch) });
    }
  }

  async listWithGame(statuses: GroupStatus[]): Promise<Group[]> {
    return [...this.items.values()].filter((group) => group.game && statuses.includes(group.status)).map(copy);
  }

  async listByOwner(ownerUid: string): Promise<Group[]> {
    return [...this.items.values()].filter((group) => group.ownerUid === ownerUid).map(copy);
  }

  async setStatus(id: string, expected: GroupStatus, next: GroupStatus): Promise<boolean> {
    const item = this.items.get(id);
    if (!item || item.status !== expected) {
      return false;
    }
    this.items.set(id, { ...item, status: next });
    return true;
  }

  async findByInviteHash(hash: string): Promise<Group | undefined> {
    const item = [...this.items.values()].find((group) => group.inviteTokenHash === hash);
    return item && copy(item);
  }

  async listDeletionDue(now: Date): Promise<Group[]> {
    return [...this.items.values()]
      .filter((group) => group.deletion && group.deletion.executeAt.getTime() <= now.getTime())
      .map(copy);
  }

  // No await between read and write, so this is atomic on the event loop.
  async consumeTelegramLink(id: string, secretHash: string, chatId: string, now: Date): Promise<boolean> {
    const item = this.items.get(id);
    if (!item || !linkUsable(item.telegramLink, secretHash, now)) {
      return false;
    }
    this.items.set(id, { ...item, telegramChatId: chatId, telegramLink: undefined, telegramLostAt: undefined });
    return true;
  }

  async listSantaDue(now: Date): Promise<Group[]> {
    return [...this.items.values()]
      .filter((g) => g.santa && !g.santa.drawnAt && !g.santa.tooFewAt && g.santa.drawAt.getTime() <= now.getTime())
      .map(copy);
  }

  async listRetentionDue(now: Date): Promise<Group[]> {
    return [...this.items.values()]
      .filter((group) => group.retentionCheckAt && group.retentionCheckAt.getTime() <= now.getTime())
      .map(copy);
  }

  async listChatDue(now: Date): Promise<Group[]> {
    return [...this.items.values()]
      .filter((group) => group.chatQueue && group.chatQueue.sendAt.getTime() <= now.getTime())
      .map(copy);
  }

  async changeChatWebhook(
    id: string,
    mutate: (current: ChatWebhook | undefined) => { hook: ChatWebhook | undefined; lostAt?: Date } | undefined,
  ): Promise<boolean> {
    const item = this.items.get(id);
    const next = item && mutate(item.chatWebhook && copy(item.chatWebhook));
    if (!item || next === undefined) {
      return false;
    }
    const updated: Group = { ...item, chatWebhook: next.hook && copy(next.hook) };
    if (next.hook === undefined) {
      delete updated.chatWebhook;
    }
    if (next.lostAt) {
      updated.chatWebhookLostAt = next.lostAt;
    }
    this.items.set(id, updated);
    return true;
  }

  async listWebhookDue(now: Date): Promise<Group[]> {
    return [...this.items.values()]
      .filter((group) => {
        const sendAt = group.chatWebhook?.queue?.sendAt;
        return sendAt !== undefined && sendAt.getTime() <= now.getTime();
      })
      .map(copy);
  }

  async delete(id: string): Promise<void> {
    this.items.delete(id);
    for (const key of [...this.personal.keys()].filter((k) => k.startsWith(`${id}/`))) {
      this.personal.delete(key);
    }
  }
}

class MemoryMembers implements MemberRepository {
  private readonly items = new Map<string, Member>();
  private readonly secretsById = new Map<string, MemberSecrets>();

  async createUnique(member: Member): Promise<Member> {
    if (this.nameTaken(member.groupId, member.nameKey, member.id)) {
      throw new NameTakenError();
    }
    if (member.telegramUserId && this.telegramTaken(member.groupId, member.telegramUserId, member.id)) {
      throw new TelegramTakenError();
    }
    this.items.set(member.id, copy(member));
    return copy(member);
  }

  async get(groupId: string, id: string): Promise<Member | undefined> {
    const item = this.items.get(id);
    return item && item.groupId === groupId ? copy(item) : undefined;
  }

  async findByName(groupId: string, nameKey: string): Promise<Member | undefined> {
    const item = [...this.items.values()].find((m) => m.groupId === groupId && m.nameKey === nameKey);
    return item && copy(item);
  }

  async list(groupId: string): Promise<Member[]> {
    return [...this.items.values()].filter((m) => m.groupId === groupId).map(copy);
  }

  async update(groupId: string, id: string, patch: Partial<Omit<Member, 'id' | 'groupId'>>): Promise<void> {
    const item = this.items.get(id);
    if (!item || item.groupId !== groupId) {
      return;
    }
    if (patch.nameKey && this.nameTaken(groupId, patch.nameKey, id)) {
      throw new NameTakenError();
    }
    if (patch.telegramUserId && this.telegramTaken(groupId, patch.telegramUserId, id)) {
      throw new TelegramTakenError();
    }
    const uid = patch.account?.uid;
    if (uid && [...this.items.values()].some((m) => m.groupId === groupId && m.account?.uid === uid && m.id !== id)) {
      throw new AccountTakenError();
    }
    this.items.set(id, { ...item, ...copy(patch) });
  }

  // No await between read and write, so this is atomic on the event loop.
  async reservePinAttempt(groupId: string, id: string, now: Date, max: number, lockMs: number): Promise<PinAttempt> {
    const key = `${groupId}/${id}`;
    const secrets = this.secretsById.get(key) ?? { pinFailures: 0 };
    const next = nextPinAttempt(secrets, now, max, lockMs);
    if (next.kind === 'attempt') {
      this.secretsById.set(key, { ...secrets, ...next.patch });
      return { kind: 'attempt', attempt: next.attempt, pinHash: secrets.pinHash };
    }
    return next;
  }

  async spendJoker(groupId: string, id: string, earned: number, use: JokerUse): Promise<SpendResult> {
    const member = this.items.get(id);
    if (!member || member.groupId !== groupId) {
      return 'none';
    }
    const next = nextJokerSpend(member.jokers, earned, use);
    if (next.result === 'spent') {
      this.items.set(id, { ...member, jokers: next.ledger });
    }
    return next.result;
  }

  async giftJoker(groupId: string, from: string, to: string, earnedFrom: number): Promise<'given' | 'none'> {
    const giver = this.items.get(from);
    const taker = this.items.get(to);
    if (!giver || !taker || giver.groupId !== groupId || taker.groupId !== groupId) {
      return 'none';
    }
    if (jokerBalance(earnedFrom, giver.jokers) < 1) {
      return 'none';
    }
    const giverLedger = ledgerOf(giver);
    const takerLedger = ledgerOf(taker);
    this.items.set(from, { ...giver, jokers: { ...giverLedger, given: giverLedger.given + 1 } });
    this.items.set(to, { ...taker, jokers: { ...takerLedger, received: takerLedger.received + 1 } });
    return 'given';
  }

  async secrets(groupId: string, id: string): Promise<MemberSecrets> {
    return copy(this.secretsById.get(`${groupId}/${id}`) ?? { pinFailures: 0 });
  }

  async updateSecrets(groupId: string, id: string, patch: Partial<MemberSecrets>): Promise<void> {
    const key = `${groupId}/${id}`;
    this.secretsById.set(key, { ...(this.secretsById.get(key) ?? { pinFailures: 0 }), ...copy(patch) });
  }

  async listByAccount(uid: string): Promise<Member[]> {
    return [...this.items.values()].filter((m) => m.account?.uid === uid).map((m) => copy(m));
  }

  async accountInUse(uid: string): Promise<boolean> {
    return (await this.listByAccount(uid)).some((m) => m.status !== 'removed');
  }

  async deleteAll(groupId: string): Promise<void> {
    for (const [id, member] of [...this.items]) {
      if (member.groupId === groupId) {
        this.items.delete(id);
        this.secretsById.delete(`${groupId}/${id}`);
      }
    }
  }

  private telegramTaken(groupId: string, telegramUserId: string, exceptId: string): boolean {
    return [...this.items.values()].some(
      (m) => m.groupId === groupId && m.telegramUserId === telegramUserId && m.id !== exceptId,
    );
  }

  private nameTaken(groupId: string, nameKey: string, exceptId: string): boolean {
    return [...this.items.values()].some((m) => m.groupId === groupId && m.nameKey === nameKey && m.id !== exceptId);
  }
}

class MemoryCells implements CellRepository {
  private readonly items = new Map<string, Cell>();

  private key = (groupId: string, dayIndex: number): string => `${groupId}/${dayIndex}`;

  async list(groupId: string): Promise<Cell[]> {
    return [...this.items.values()]
      .filter((cell) => cell.groupId === groupId)
      .sort((a, b) => a.dayIndex - b.dayIndex)
      .map(copy);
  }

  async get(groupId: string, dayIndex: number): Promise<Cell | undefined> {
    const item = this.items.get(this.key(groupId, dayIndex));
    return item && copy(item);
  }

  async replaceAll(groupId: string, cells: Cell[]): Promise<void> {
    for (const cell of [...this.items.values()].filter((item) => item.groupId === groupId)) {
      this.items.delete(this.key(groupId, cell.dayIndex));
    }
    for (const cell of cells) {
      this.items.set(this.key(groupId, cell.dayIndex), copy(cell));
    }
  }

  async transition(
    groupId: string,
    dayIndex: number,
    expected: CellState,
    patch: Partial<Omit<Cell, 'groupId' | 'dayIndex'>>,
    options?: { absent?: keyof Cell },
  ): Promise<boolean> {
    const item = this.items.get(this.key(groupId, dayIndex));
    if (!item || item.state !== expected || (options?.absent && item[options.absent] !== undefined)) {
      return false;
    }
    const next: Cell = { ...item, ...copy(patch) };
    for (const [field, value] of Object.entries(patch)) {
      if (value === undefined) {
        delete (next as unknown as Record<string, unknown>)[field];
      }
    }
    this.items.set(this.key(groupId, dayIndex), next);
    return true;
  }

  async castVote(
    groupId: string,
    dayIndex: number,
    memberId: string,
    option: number,
    now: Date,
  ): Promise<'cast' | 'closed'> {
    const item = this.items.get(this.key(groupId, dayIndex));
    if (item?.state !== 'voting' || !item.vote || item.vote.deadlineAt.getTime() <= now.getTime()) {
      return 'closed';
    }
    const vote = { ...item.vote, ballots: { ...item.vote.ballots, [memberId]: option } };
    this.items.set(this.key(groupId, dayIndex), { ...item, vote });
    return 'cast';
  }

  async openBySpin(
    groupId: string,
    day: number,
    expected: CellState,
    winnerDay: number,
    patch: Partial<Omit<Cell, 'groupId' | 'dayIndex' | 'task'>>,
  ): Promise<'won' | 'lost' | 'retry'> {
    const current = this.items.get(this.key(groupId, day));
    if (!current || current.state !== expected) {
      return 'lost';
    }
    const winner = this.items.get(this.key(groupId, winnerDay));
    if (!winner || (winnerDay !== day && winner.state !== 'closed')) {
      return 'retry';
    }
    this.items.set(this.key(groupId, day), { ...current, ...copy(patch), task: winner.task });
    if (winnerDay !== day) {
      this.items.set(this.key(groupId, winnerDay), { ...winner, task: current.task });
    }
    return 'won';
  }

  async swapTasks(
    groupId: string,
    a: number,
    b: number,
    onlyIf: (cellA: Cell, cellB: Cell) => boolean,
  ): Promise<boolean> {
    const first = this.items.get(this.key(groupId, a));
    const second = this.items.get(this.key(groupId, b));
    if (!first || !second || !onlyIf(copy(first), copy(second))) {
      return false;
    }
    this.items.set(this.key(groupId, a), { ...first, task: second.task });
    this.items.set(this.key(groupId, b), { ...second, task: first.task });
    return true;
  }

  async markRevealed(groupId: string, dayIndex: number, at: Date): Promise<boolean> {
    const item = this.items.get(this.key(groupId, dayIndex));
    if (!item || item.revealedAt) {
      return false;
    }
    this.items.set(this.key(groupId, dayIndex), { ...item, revealedAt: new Date(at) });
    return true;
  }
}

class MemorySubmissions implements SubmissionRepository {
  private readonly items = new Map<string, Submission>();

  private key = (groupId: string, dayIndex: number, memberId: string): string => `${groupId}/${dayIndex}/${memberId}`;

  async get(groupId: string, dayIndex: number, memberId: string): Promise<Submission | undefined> {
    const item = this.items.get(this.key(groupId, dayIndex, memberId));
    return item && copy(item);
  }

  async listDay(groupId: string, dayIndex: number): Promise<Submission[]> {
    return [...this.items.values()].filter((s) => s.groupId === groupId && s.dayIndex === dayIndex).map(copy);
  }

  async setHideFromFinal(groupId: string, dayIndex: number, memberId: string, hidden: boolean): Promise<boolean> {
    const key = this.key(groupId, dayIndex, memberId);
    const item = this.items.get(key);
    if (!item) {
      return false;
    }
    this.items.set(key, { ...item, hideFromFinal: hidden });
    return true;
  }

  async setCaption(
    groupId: string,
    dayIndex: number,
    memberId: string,
    version: string,
    caption: string | undefined,
  ): Promise<'ok' | 'mismatch' | 'missing'> {
    const key = this.key(groupId, dayIndex, memberId);
    const item = this.items.get(key);
    if (!item) {
      return 'missing';
    }
    if (item.version !== version) {
      return 'mismatch';
    }
    const next = { ...item, caption };
    if (caption === undefined) {
      delete next.caption;
    }
    this.items.set(key, next);
    return 'ok';
  }

  async recordView(groupId: string, dayIndex: number, memberId: string, viewerId: string, at: Date): Promise<void> {
    const key = this.key(groupId, dayIndex, memberId);
    const item = this.items.get(key);
    if (item && !item.viewers?.[viewerId]) {
      this.items.set(key, { ...item, viewers: { ...item.viewers, [viewerId]: at } });
    }
  }

  async listByGroup(groupId: string, days: number): Promise<Submission[]> {
    return [...this.items.values()].filter((s) => s.groupId === groupId && s.dayIndex < days).map(copy);
  }

  async listMember(groupId: string, memberId: string, days: number): Promise<Submission[]> {
    return [...this.items.values()]
      .filter((s) => s.groupId === groupId && s.memberId === memberId && s.dayIndex < days)
      .map(copy);
  }

  // No await between read and write, so this is atomic on the event loop.
  async put(submission: Submission, expectedVersion: string | null): Promise<'created' | 'replaced' | 'conflict'> {
    const key = this.key(submission.groupId, submission.dayIndex, submission.memberId);
    const current = this.items.get(key);
    if (expectedVersion === null ? current : current?.version !== expectedVersion || current.status === 'hidden') {
      return 'conflict';
    }
    this.items.set(key, copy(submission));
    return current ? 'replaced' : 'created';
  }

  async setStatus(
    groupId: string,
    dayIndex: number,
    memberId: string,
    status: Submission['status'],
    at: Date,
  ): Promise<boolean> {
    const key = this.key(groupId, dayIndex, memberId);
    const current = this.items.get(key);
    if (!current) {
      return false;
    }
    const next: Submission = { ...current, status, hiddenAt: status === 'hidden' ? at : undefined };
    if (status === 'visible') {
      delete next.hiddenAt;
    }
    this.items.set(key, next);
    return true;
  }

  async delete(groupId: string, dayIndex: number, memberId: string): Promise<void> {
    this.items.delete(this.key(groupId, dayIndex, memberId));
  }
}

class MemoryComments implements CommentRepository {
  private readonly items = new Map<string, Comment>();

  private key = (groupId: string, id: string): string => `${groupId}/${id}`;

  async add(comment: Comment): Promise<void> {
    this.items.set(this.key(comment.groupId, comment.id), copy(comment));
  }

  async get(groupId: string, id: string): Promise<Comment | undefined> {
    const found = this.items.get(this.key(groupId, id));
    return found && copy(found);
  }

  async listForPhoto(groupId: string, dayIndex: number, authorMemberId: string): Promise<Comment[]> {
    return [...this.items.values()]
      .filter((c) => c.groupId === groupId && c.dayIndex === dayIndex && c.authorMemberId === authorMemberId)
      .sort((a, b) => a.createdAt.getTime() - b.createdAt.getTime() || (a.id < b.id ? -1 : 1))
      .map(copy);
  }

  async countsByGroup(groupId: string, excluding?: ReadonlySet<string>): Promise<Map<string, number>> {
    const counts = new Map<string, number>();
    for (const c of this.items.values()) {
      if (c.groupId === groupId && !excluding?.has(c.memberId)) {
        const key = `${c.dayIndex}/${c.authorMemberId}`;
        counts.set(key, (counts.get(key) ?? 0) + 1);
      }
    }
    return counts;
  }

  async updateText(groupId: string, id: string, text: string, editedAt: Date): Promise<boolean> {
    const found = this.items.get(this.key(groupId, id));
    if (!found) {
      return false;
    }
    this.items.set(this.key(groupId, id), copy({ ...found, text, editedAt }));
    return true;
  }

  async delete(groupId: string, id: string): Promise<void> {
    this.items.delete(this.key(groupId, id));
  }

  async deleteForPhoto(groupId: string, dayIndex: number, authorMemberId: string): Promise<void> {
    for (const [key, c] of this.items) {
      if (c.groupId === groupId && c.dayIndex === dayIndex && c.authorMemberId === authorMemberId) {
        this.items.delete(key);
      }
    }
  }

  async deleteInvolving(groupId: string, memberId: string): Promise<void> {
    for (const [key, c] of this.items) {
      if (c.groupId === groupId && (c.memberId === memberId || c.authorMemberId === memberId)) {
        this.items.delete(key);
      }
    }
  }
}

class MemoryNotifications implements NotificationRepository {
  private readonly items = new Map<string, Notification>();

  private key = (groupId: string, id: string): string => `${groupId}/${id}`;

  async addOnce(notification: Notification): Promise<boolean> {
    const key = this.key(notification.groupId, notification.id);
    if (this.items.has(key)) {
      return false;
    }
    this.items.set(key, copy(notification));
    return true;
  }

  async put(notification: Notification): Promise<void> {
    this.items.set(this.key(notification.groupId, notification.id), copy(notification));
  }

  async get(groupId: string, id: string): Promise<Notification | undefined> {
    const found = this.items.get(this.key(groupId, id));
    return found && copy(found);
  }

  async markPushed(groupId: string, id: string, at: Date): Promise<void> {
    const found = this.items.get(this.key(groupId, id));
    if (found) {
      found.pushedAt = new Date(at);
    }
  }

  async list(groupId: string, memberId: string, limit: number): Promise<Notification[]> {
    return this.of(groupId, memberId).slice(0, limit).map(copy);
  }

  async markRead(groupId: string, memberId: string, ids: string[] | undefined, at: Date): Promise<number> {
    let changed = 0;
    for (const n of this.of(groupId, memberId)) {
      if (!n.readAt && (!ids || ids.includes(n.id))) {
        n.readAt = new Date(at);
        changed++;
      }
    }
    return changed;
  }

  async trim(groupId: string, memberId: string, keep: number): Promise<void> {
    for (const n of this.of(groupId, memberId).slice(keep)) {
      this.items.delete(this.key(groupId, n.id));
    }
  }

  async deleteInvolving(groupId: string, memberId: string): Promise<void> {
    for (const [key, n] of this.items) {
      if (n.groupId === groupId && (n.memberId === memberId || n.actorMemberId === memberId)) {
        this.items.delete(key);
      }
    }
  }

  /** Live references, newest first. */
  private of(groupId: string, memberId: string): Notification[] {
    return [...this.items.values()]
      .filter((n) => n.groupId === groupId && n.memberId === memberId)
      .sort((a, b) => b.createdAt.getTime() - a.createdAt.getTime() || (a.id < b.id ? 1 : -1));
  }
}

class MemoryLikes implements LikeRepository {
  private readonly items = new Map<string, Like>();

  private key = (groupId: string, dayIndex: number, author: string, liker: string): string =>
    `${groupId}/${dayIndex}/${author}/${liker}`;

  async add(like: Like): Promise<boolean> {
    const key = this.key(like.groupId, like.dayIndex, like.authorMemberId, like.likerMemberId);
    if (this.items.has(key)) {
      return false;
    }
    this.items.set(key, copy(like));
    return true;
  }

  async remove(groupId: string, dayIndex: number, authorMemberId: string, likerMemberId: string): Promise<boolean> {
    return this.items.delete(this.key(groupId, dayIndex, authorMemberId, likerMemberId));
  }

  async listByGroup(groupId: string): Promise<Like[]> {
    return [...this.items.values()].filter((l) => l.groupId === groupId).map(copy);
  }

  async listByDay(groupId: string, dayIndex: number): Promise<Like[]> {
    return [...this.items.values()].filter((l) => l.groupId === groupId && l.dayIndex === dayIndex).map(copy);
  }

  async deleteForPhoto(groupId: string, dayIndex: number, authorMemberId: string): Promise<void> {
    for (const [key, l] of this.items) {
      if (l.groupId === groupId && l.dayIndex === dayIndex && l.authorMemberId === authorMemberId) {
        this.items.delete(key);
      }
    }
  }

  async deleteInvolving(groupId: string, memberId: string): Promise<void> {
    for (const [key, l] of this.items) {
      if (l.groupId === groupId && (l.authorMemberId === memberId || l.likerMemberId === memberId)) {
        this.items.delete(key);
      }
    }
  }
}

class MemoryComplaints implements ComplaintRepository {
  private readonly items = new Map<string, Complaint>();

  private key = (c: Pick<Complaint, 'groupId' | 'id'>): string => `${c.groupId}/${c.id}`;

  async add(complaint: Complaint): Promise<boolean> {
    const existing = this.items.get(this.key(complaint));
    if (existing?.status === 'open') {
      return false;
    }
    // A complaint closed earlier counts again when the same person complains anew.
    this.items.set(this.key(complaint), copy(complaint));
    return true;
  }

  async listOpen(groupId: string): Promise<Complaint[]> {
    return [...this.items.values()].filter((c) => c.groupId === groupId && c.status === 'open').map(copy);
  }

  async openCount(groupId: string, dayIndex: number, authorMemberId: string): Promise<number> {
    return [...this.items.values()].filter(
      (c) =>
        c.groupId === groupId && c.dayIndex === dayIndex && c.authorMemberId === authorMemberId && c.status === 'open',
    ).length;
  }

  async resolve(groupId: string, dayIndex: number, authorMemberId: string, at: Date): Promise<number> {
    let closed = 0;
    for (const [key, c] of this.items) {
      if (
        c.groupId === groupId &&
        c.dayIndex === dayIndex &&
        c.authorMemberId === authorMemberId &&
        c.status === 'open'
      ) {
        this.items.set(key, { ...c, status: 'resolved', resolvedAt: at });
        closed++;
      }
    }
    return closed;
  }

  async deleteInvolving(groupId: string, memberId: string): Promise<void> {
    for (const [key, c] of this.items) {
      if (c.groupId === groupId && (c.authorMemberId === memberId || c.complainerMemberId === memberId)) {
        this.items.delete(key);
      }
    }
  }
}

class MemorySanta implements SantaRepository {
  private readonly items = new Map<string, SantaEntry>();

  constructor(private readonly groups: MemoryGroups) {}

  private key = (groupId: string, memberId: string): string => `${groupId}/${memberId}`;

  async get(groupId: string, memberId: string): Promise<SantaEntry | undefined> {
    const found = this.items.get(this.key(groupId, memberId));
    return found && copy(found);
  }

  async list(groupId: string): Promise<SantaEntry[]> {
    return [...this.items.values()].filter((e) => e.groupId === groupId).map(copy);
  }

  async put(entry: SantaEntry): Promise<void> {
    this.items.set(this.key(entry.groupId, entry.memberId), copy(entry));
  }

  // No await between the read and the write, so this is atomic on the event loop.
  async change(
    groupId: string,
    memberId: string,
    mutate: (current: SantaEntry | undefined, drawnAt: Date | undefined) => SantaEntry | null | undefined,
  ): Promise<SantaEntry | undefined> {
    const key = this.key(groupId, memberId);
    const current = this.items.get(key);
    const next = mutate(current && copy(current), this.groups.santaOf(groupId)?.drawnAt);
    if (next === null) {
      this.items.delete(key);
      return undefined;
    }
    if (next !== undefined) {
      this.items.set(key, copy(next));
    }
    const left = this.items.get(key);
    return left && copy(left);
  }

  async delete(groupId: string, memberId: string): Promise<void> {
    this.items.delete(this.key(groupId, memberId));
  }

  async deleteAll(groupId: string): Promise<void> {
    for (const entry of [...this.items.values()]) {
      if (entry.groupId === groupId) {
        this.items.delete(this.key(groupId, entry.memberId));
      }
    }
  }

  // No await between the checks and the writes, so this is atomic on the event loop.
  async assign(groupId: string, pairs: Map<string, string>, drawnAt: Date): Promise<boolean> {
    if ([...pairs.keys()].some((giver) => !this.items.has(this.key(groupId, giver)))) {
      return false;
    }
    if (!this.groups.claimSantaDraw(groupId, drawnAt)) {
      return false;
    }
    for (const [giver, receiver] of pairs) {
      const key = this.key(groupId, giver);
      this.items.set(key, { ...this.items.get(key)!, receiverMemberId: receiver });
    }
    return true;
  }
}

class MemoryReports implements ReportRepository {
  private readonly items = new Map<string, Report>();

  private key = (r: Pick<Report, 'groupId' | 'id'>): string => `${r.groupId}/${r.id}`;

  async add(report: Report): Promise<boolean> {
    if (this.items.get(this.key(report))?.status === 'open') {
      return false;
    }
    this.items.set(this.key(report), copy(report));
    return true;
  }

  async listOpen(groupId: string): Promise<Report[]> {
    return [...this.items.values()].filter((r) => r.groupId === groupId && r.status === 'open').map(copy);
  }

  async resolveComment(groupId: string, commentId: string, at: Date): Promise<number> {
    return this.close(groupId, at, (r) => r.target === 'comment' && r.commentId === commentId);
  }

  async resolveMember(groupId: string, memberId: string, at: Date): Promise<number> {
    return this.close(groupId, at, (r) => r.target === 'member' && r.targetMemberId === memberId);
  }

  async deleteInvolving(groupId: string, memberId: string): Promise<void> {
    for (const [key, r] of this.items) {
      if (r.groupId === groupId && (r.targetMemberId === memberId || r.reporterMemberId === memberId)) {
        this.items.delete(key);
      }
    }
  }

  private close(groupId: string, at: Date, matches: (r: Report) => boolean): number {
    let closed = 0;
    for (const [key, r] of this.items) {
      if (r.groupId === groupId && r.status === 'open' && matches(r)) {
        this.items.set(key, { ...r, status: 'resolved', resolvedAt: at });
        closed++;
      }
    }
    return closed;
  }
}

export function createMemoryRepositories(): {
  cells: CellRepository;
  organizers: OrganizerRepository;
  sessions: SessionRepository;
  groups: GroupRepository;
  members: MemberRepository;
  submissions: SubmissionRepository;
  complaints: ComplaintRepository;
  reports: ReportRepository;
  likes: LikeRepository;
  comments: CommentRepository;
  notifications: NotificationRepository;
  santa: SantaRepository;
} {
  const groups = new MemoryGroups();
  return {
    santa: new MemorySanta(groups),
    comments: new MemoryComments(),
    notifications: new MemoryNotifications(),
    likes: new MemoryLikes(),
    submissions: new MemorySubmissions(),
    complaints: new MemoryComplaints(),
    reports: new MemoryReports(),
    cells: new MemoryCells(),
    organizers: new MemoryOrganizers(),
    sessions: new MemorySessions(),
    groups,
    members: new MemoryMembers(),
  };
}
