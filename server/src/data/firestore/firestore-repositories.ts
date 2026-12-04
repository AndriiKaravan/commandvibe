import { JokerUse, SpendResult, jokerBalance, ledgerOf, nextJokerSpend } from '../jokers';
import { createHash } from 'node:crypto';
import { DocumentReference, FieldPath, FieldValue, Firestore, Timestamp } from 'firebase-admin/firestore';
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

type Stored = Record<string, unknown>;

/** Firestore keeps dates as Timestamps; the rest of the server sees Dates. */
function fromStore<T>(data: Stored | undefined): T | undefined {
  if (!data) {
    return undefined;
  }
  return convert(data, (value) => (value instanceof Timestamp ? value.toDate() : undefined)) as T;
}

function toStore(data: object): Stored {
  return convert(data, (value) => (value instanceof Date ? Timestamp.fromDate(value) : undefined)) as Stored;
}

/** Like [toStore], but a key patched with `undefined` deletes the stored field. */
function toPatch(patch: object): Stored {
  const stored = toStore(patch);
  for (const [key, value] of Object.entries(patch)) {
    if (value === undefined) {
      stored[key] = FieldValue.delete();
    }
  }
  return stored;
}

function convert(value: unknown, leaf: (value: unknown) => unknown): unknown {
  const replaced = leaf(value);
  if (replaced !== undefined) {
    return replaced;
  }
  if (Array.isArray(value)) {
    return value.map((item) => convert(item, leaf));
  }
  if (value && typeof value === 'object' && value.constructor === Object) {
    return Object.fromEntries(
      Object.entries(value)
        .filter(([, item]) => item !== undefined)
        .map(([key, item]) => [key, convert(item, leaf)]),
    );
  }
  return value;
}

// Name keys are free text ('.', '..', '__x__' are invalid document ids); a hash never is.
const nameDocId = (nameKey: string): string => createHash('sha256').update(nameKey).digest('hex');

class FirestoreOrganizers implements OrganizerRepository {
  constructor(private readonly db: Firestore) {}

  async upsert(organizer: Organizer): Promise<void> {
    await this.db.doc(`organizers/${organizer.uid}`).set(toStore(organizer), { merge: true });
  }

  async get(uid: string): Promise<Organizer | undefined> {
    return fromStore<Organizer>((await this.db.doc(`organizers/${uid}`).get()).data());
  }

  async saveGameSummary(uid: string, summary: GameSummary): Promise<void> {
    await this.db.runTransaction(async (tx) => {
      const ref = this.db.doc(`organizers/${uid}`);
      const current = fromStore<Organizer>((await tx.get(ref)).data());
      if (current) {
        tx.update(ref, toPatch({ gameSummaries: nextGameSummaries(current.gameSummaries, summary) }));
      }
    });
  }

  async delete(uid: string): Promise<void> {
    await this.db.doc(`organizers/${uid}`).delete();
  }
}

class FirestoreSessions implements SessionRepository {
  constructor(private readonly db: Firestore) {}

  async create(session: Session): Promise<void> {
    await this.db.doc(`sessions/${session.id}`).create(toStore(session));
  }

  async get(id: string): Promise<Session | undefined> {
    return fromStore<Session>((await this.db.doc(`sessions/${id}`).get()).data());
  }

  async update(id: string, patch: Partial<Omit<Session, 'id'>>): Promise<void> {
    await this.db.doc(`sessions/${id}`).update(toPatch(patch));
  }

  async rotateRefresh(id: string, expectedHash: string, nextHash: string): Promise<boolean> {
    return this.db.runTransaction(async (tx) => {
      const ref = this.db.doc(`sessions/${id}`);
      const current = (await tx.get(ref)).data();
      if (!current || current.revokedAt || current.refreshTokenHash !== expectedHash) {
        return false;
      }
      tx.update(ref, { refreshTokenHash: nextHash });
      return true;
    });
  }

  async revokeAllFor(subjectId: string, at: Date): Promise<void> {
    const open = await this.db.collection('sessions').where('subject.id', '==', subjectId).get();
    const batch = this.db.batch();
    for (const doc of open.docs) {
      if (!doc.get('revokedAt')) {
        batch.update(doc.ref, { revokedAt: Timestamp.fromDate(at) });
      }
    }
    await batch.commit();
  }

  async deleteAllFor(subjectId: string): Promise<void> {
    const found = await this.db.collection('sessions').where('subject.id', '==', subjectId).get();
    await deleteAll(this.db, found.docs);
  }
}

class FirestoreGroups implements GroupRepository {
  constructor(private readonly db: Firestore) {}

  async create(group: Group): Promise<void> {
    await this.db.doc(`groups/${group.id}`).create(toStore(group));
  }

  async get(id: string): Promise<Group | undefined> {
    return fromStore<Group>((await this.db.doc(`groups/${id}`).get()).data());
  }

  async update(id: string, patch: Partial<Omit<Group, 'id'>>): Promise<void> {
    await this.db.doc(`groups/${id}`).update(toPatch(patch));
  }

  async listWithGame(statuses: GroupStatus[]): Promise<Group[]> {
    const found = await this.db.collection('groups').where('status', 'in', statuses).get();
    return found.docs.map((doc) => fromStore<Group>(doc.data()) as Group).filter((group) => group.game);
  }

  async listByOwner(ownerUid: string): Promise<Group[]> {
    const found = await this.db.collection('groups').where('ownerUid', '==', ownerUid).get();
    return found.docs.map((doc) => fromStore<Group>(doc.data()) as Group);
  }

  async setStatus(id: string, expected: GroupStatus, next: GroupStatus): Promise<boolean> {
    return this.db.runTransaction(async (tx) => {
      const ref = this.db.doc(`groups/${id}`);
      if ((await tx.get(ref)).data()?.status !== expected) {
        return false;
      }
      tx.update(ref, { status: next });
      return true;
    });
  }

  async findByInviteHash(hash: string): Promise<Group | undefined> {
    const found = await this.db.collection('groups').where('inviteTokenHash', '==', hash).limit(1).get();
    return fromStore<Group>(found.docs[0]?.data());
  }

  async listDeletionDue(now: Date): Promise<Group[]> {
    const found = await this.db.collection('groups').where('deletion.executeAt', '<=', Timestamp.fromDate(now)).get();
    return found.docs.map((doc) => fromStore<Group>(doc.data()) as Group);
  }

  async consumeTelegramLink(id: string, secretHash: string, chatId: string, now: Date): Promise<boolean> {
    return this.db.runTransaction(async (tx) => {
      const ref = this.db.doc(`groups/${id}`);
      const group = fromStore<Group>((await tx.get(ref)).data());
      if (!group || !linkUsable(group.telegramLink, secretHash, now)) {
        return false;
      }
      tx.update(ref, toPatch({ telegramChatId: chatId, telegramLink: undefined, telegramLostAt: undefined }));
      return true;
    });
  }

  async listChatDue(now: Date): Promise<Group[]> {
    const found = await this.db.collection('groups').where('chatQueue.sendAt', '<=', Timestamp.fromDate(now)).get();
    return found.docs.map((doc) => fromStore<Group>(doc.data()) as Group);
  }

  async changeChatWebhook(
    id: string,
    mutate: (current: ChatWebhook | undefined) => { hook: ChatWebhook | undefined; lostAt?: Date } | undefined,
  ): Promise<boolean> {
    return this.db.runTransaction(async (tx) => {
      const ref = this.db.doc(`groups/${id}`);
      const snapshot = await tx.get(ref);
      const next = snapshot.exists ? mutate(fromStore<Group>(snapshot.data())?.chatWebhook) : undefined;
      if (next === undefined) {
        return false;
      }
      tx.update(ref, toPatch({ chatWebhook: next.hook, ...(next.lostAt ? { chatWebhookLostAt: next.lostAt } : {}) }));
      return true;
    });
  }

  async listWebhookDue(now: Date): Promise<Group[]> {
    const found = await this.db
      .collection('groups')
      .where('chatWebhook.queue.sendAt', '<=', Timestamp.fromDate(now))
      .get();
    return found.docs.map((doc) => fromStore<Group>(doc.data()) as Group);
  }

  private personal(groupId: string) {
    return this.db.collection(`groups/${groupId}/personalInvites`);
  }

  async addPersonalInvites(groupId: string, invites: PersonalInvite[]): Promise<void> {
    const batch = this.db.batch();
    for (const invite of invites) {
      batch.set(this.personal(groupId).doc(invite.codeHash), toStore(invite));
    }
    await batch.commit();
  }

  async getPersonalInvite(groupId: string, codeHash: string): Promise<PersonalInvite | undefined> {
    return fromStore<PersonalInvite>((await this.personal(groupId).doc(codeHash).get()).data());
  }

  async usePersonalInvite(groupId: string, codeHash: string, memberId: string): Promise<boolean> {
    const ref = this.personal(groupId).doc(codeHash);
    return this.db.runTransaction(async (tx) => {
      const found = await tx.get(ref);
      if (!found.exists || found.data()?.usedBy) {
        return false;
      }
      tx.update(ref, { usedBy: memberId });
      return true;
    });
  }

  async forgetPersonalInvitesOf(groupId: string, memberId: string): Promise<void> {
    const used = await this.personal(groupId).where('usedBy', '==', memberId).get();
    await Promise.all(used.docs.map((doc) => doc.ref.delete()));
  }

  async changeSanta(
    id: string,
    mutate: (current: SantaSettings | undefined) => SantaSettings | undefined,
  ): Promise<boolean> {
    return this.db.runTransaction(async (tx) => {
      const ref = this.db.doc(`groups/${id}`);
      const snapshot = await tx.get(ref);
      const next = snapshot.exists ? mutate(fromStore<Group>(snapshot.data())?.santa) : undefined;
      if (next === undefined) {
        return false;
      }
      tx.update(ref, { santa: toStore(next) });
      return true;
    });
  }

  async listPersonalInvites(groupId: string): Promise<PersonalInvite[]> {
    return (await this.personal(groupId).get()).docs.map(
      (doc) => fromStore<PersonalInvite>(doc.data()) as PersonalInvite,
    );
  }

  async listSantaDue(now: Date): Promise<Group[]> {
    const found = await this.db.collection('groups').where('santa.drawAt', '<=', Timestamp.fromDate(now)).get();
    return found.docs
      .map((doc) => fromStore<Group>(doc.data()) as Group)
      .filter((g) => !g.santa?.drawnAt && !g.santa?.tooFewAt);
  }

  async listRetentionDue(now: Date): Promise<Group[]> {
    const found = await this.db.collection('groups').where('retentionCheckAt', '<=', Timestamp.fromDate(now)).get();
    return found.docs.map((doc) => fromStore<Group>(doc.data()) as Group);
  }

  async delete(id: string): Promise<void> {
    await this.db.recursiveDelete(this.db.doc(`groups/${id}`));
  }
}

class FirestoreMembers implements MemberRepository {
  constructor(private readonly db: Firestore) {}

  private memberRef(groupId: string, id: string) {
    return this.db.doc(`groups/${groupId}/members/${id}`);
  }

  private nameRef(groupId: string, nameKey: string) {
    return this.db.doc(`groups/${groupId}/nameIndex/${nameDocId(nameKey)}`);
  }

  /** One document per linked account uid: what makes "one member per account in a group" hold under concurrency. */
  private accountRef(groupId: string, uid: string) {
    return this.db.doc(`groups/${groupId}/accountIndex/${uid}`);
  }

  private telegramRef(groupId: string, telegramUserId: string) {
    return this.db.doc(`groups/${groupId}/telegramIndex/${telegramUserId}`);
  }

  private secretsRef(groupId: string, id: string) {
    return this.db.doc(`groups/${groupId}/members/${id}/private/secrets`);
  }

  async createUnique(member: Member): Promise<Member> {
    try {
      await this.db.runTransaction(async (tx) => {
        const name = await tx.get(this.nameRef(member.groupId, member.nameKey));
        const telegram = member.telegramUserId
          ? await tx.get(this.telegramRef(member.groupId, member.telegramUserId))
          : undefined;
        if (name.exists) {
          throw new NameTakenError();
        }
        if (telegram?.exists) {
          throw new TelegramTakenError();
        }
        tx.create(this.nameRef(member.groupId, member.nameKey), { memberId: member.id });
        if (member.telegramUserId) {
          tx.create(this.telegramRef(member.groupId, member.telegramUserId), { memberId: member.id });
        }
        tx.create(this.memberRef(member.groupId, member.id), toStore(member));
      });
    } catch (error) {
      // Under contention the loser can reach the commit before it sees the winner's key: gRPC ALREADY_EXISTS (6).
      if ((error as { code?: number }).code === 6) {
        throw await this.takenKey(member);
      }
      throw error;
    }
    return member;
  }

  /** Which unique key the winner of a race took: the name, or else the Telegram account. */
  private async takenKey(member: Member): Promise<Error> {
    const name = await this.nameRef(member.groupId, member.nameKey).get();
    return name.exists || !member.telegramUserId ? new NameTakenError() : new TelegramTakenError();
  }

  async get(groupId: string, id: string): Promise<Member | undefined> {
    return fromStore<Member>((await this.memberRef(groupId, id).get()).data());
  }

  async findByName(groupId: string, nameKey: string): Promise<Member | undefined> {
    const name = await this.nameRef(groupId, nameKey).get();
    const memberId = name.get('memberId') as string | undefined;
    return memberId ? this.get(groupId, memberId) : undefined;
  }

  async list(groupId: string): Promise<Member[]> {
    const docs = await this.db.collection(`groups/${groupId}/members`).get();
    return docs.docs.map((doc) => fromStore<Member>(doc.data()) as Member);
  }

  async update(groupId: string, id: string, patch: Partial<Omit<Member, 'id' | 'groupId'>>): Promise<void> {
    await this.db.runTransaction(async (tx) => {
      const current = fromStore<Member>((await tx.get(this.memberRef(groupId, id))).data());
      if (!current) {
        return;
      }
      const renamed = patch.nameKey && patch.nameKey !== current.nameKey ? patch.nameKey : undefined;
      const rebinding = 'telegramUserId' in patch && patch.telegramUserId !== current.telegramUserId;
      // Firestore wants every read before the first write.
      const nameTaken = renamed ? (await tx.get(this.nameRef(groupId, renamed))).exists : false;
      const telegramTaken =
        rebinding && patch.telegramUserId
          ? (await tx.get(this.telegramRef(groupId, patch.telegramUserId))).exists
          : false;
      const oldUid = current.account?.uid;
      const newUid = 'account' in patch ? patch.account?.uid : oldUid;
      const relinking = newUid !== oldUid;
      const accountTaken = relinking && newUid ? (await tx.get(this.accountRef(groupId, newUid))).exists : false;
      if (accountTaken) {
        throw new AccountTakenError();
      }
      if (nameTaken) {
        throw new NameTakenError();
      }
      if (telegramTaken) {
        throw new TelegramTakenError();
      }
      if (renamed) {
        tx.delete(this.nameRef(groupId, current.nameKey));
        tx.create(this.nameRef(groupId, renamed), { memberId: id });
      }
      if (rebinding) {
        if (current.telegramUserId) {
          tx.delete(this.telegramRef(groupId, current.telegramUserId));
        }
        if (patch.telegramUserId) {
          tx.create(this.telegramRef(groupId, patch.telegramUserId), { memberId: id });
        }
      }
      if (relinking) {
        if (oldUid) {
          tx.delete(this.accountRef(groupId, oldUid));
        }
        if (newUid) {
          tx.create(this.accountRef(groupId, newUid), { memberId: id });
        }
      }
      tx.update(this.memberRef(groupId, id), toPatch(patch));
    });
  }

  async reservePinAttempt(groupId: string, id: string, now: Date, max: number, lockMs: number): Promise<PinAttempt> {
    return this.db.runTransaction(async (tx) => {
      const ref = this.secretsRef(groupId, id);
      const secrets: MemberSecrets = { pinFailures: 0, ...fromStore<MemberSecrets>((await tx.get(ref)).data()) };
      const next = nextPinAttempt(secrets, now, max, lockMs);
      if (next.kind === 'locked') {
        return next;
      }
      tx.set(ref, toPatch(next.patch), { merge: true });
      return { kind: 'attempt', attempt: next.attempt, pinHash: secrets.pinHash };
    });
  }

  async spendJoker(groupId: string, id: string, earned: number, use: JokerUse): Promise<SpendResult> {
    return this.db.runTransaction(async (tx) => {
      const ref = this.memberRef(groupId, id);
      const member = fromStore<Member>((await tx.get(ref)).data());
      if (!member) {
        return 'none';
      }
      const next = nextJokerSpend(member.jokers, earned, use);
      if (next.result === 'spent') {
        tx.update(ref, { jokers: next.ledger });
      }
      return next.result;
    });
  }

  async giftJoker(groupId: string, from: string, to: string, earnedFrom: number): Promise<'given' | 'none'> {
    return this.db.runTransaction(async (tx) => {
      const [giverSnap, takerSnap] = await tx.getAll(this.memberRef(groupId, from), this.memberRef(groupId, to));
      const giver = fromStore<Member>(giverSnap.data());
      const taker = fromStore<Member>(takerSnap.data());
      if (!giver || !taker || jokerBalance(earnedFrom, giver.jokers) < 1) {
        return 'none';
      }
      const giverLedger = ledgerOf(giver);
      const takerLedger = ledgerOf(taker);
      tx.update(giverSnap.ref, { jokers: { ...giverLedger, given: giverLedger.given + 1 } });
      tx.update(takerSnap.ref, { jokers: { ...takerLedger, received: takerLedger.received + 1 } });
      return 'given';
    });
  }

  async secrets(groupId: string, id: string): Promise<MemberSecrets> {
    const data = fromStore<MemberSecrets>((await this.secretsRef(groupId, id).get()).data());
    return { pinFailures: 0, ...data };
  }

  async updateSecrets(groupId: string, id: string, patch: Partial<MemberSecrets>): Promise<void> {
    await this.secretsRef(groupId, id).set(toPatch(patch), { merge: true });
  }

  // Needs the collection-group index on members.account.uid (firestore.indexes.json).
  async listByAccount(uid: string): Promise<Member[]> {
    const found = await this.db.collectionGroup('members').where('account.uid', '==', uid).get();
    return found.docs.map((doc) => fromStore<Member>(doc.data()) as Member);
  }

  async accountInUse(uid: string): Promise<boolean> {
    return (await this.listByAccount(uid)).some((member) => member.status !== 'removed');
  }

  async deleteAll(groupId: string): Promise<void> {
    await this.db.recursiveDelete(this.db.collection(`groups/${groupId}/members`));
    await this.db.recursiveDelete(this.db.collection(`groups/${groupId}/nameIndex`));
    await this.db.recursiveDelete(this.db.collection(`groups/${groupId}/telegramIndex`));
    await this.db.recursiveDelete(this.db.collection(`groups/${groupId}/accountIndex`));
  }
}

class FirestoreCells implements CellRepository {
  constructor(private readonly db: Firestore) {}

  // Two digits keep the ids in day order (a month is at most 31 days).
  private ref(groupId: string, dayIndex: number) {
    return this.db.doc(`groups/${groupId}/cells/${String(dayIndex).padStart(2, '0')}`);
  }

  async list(groupId: string): Promise<Cell[]> {
    const found = await this.db.collection(`groups/${groupId}/cells`).orderBy('dayIndex').get();
    return found.docs.map((doc) => fromStore<Cell>(doc.data()) as Cell);
  }

  async get(groupId: string, dayIndex: number): Promise<Cell | undefined> {
    return fromStore<Cell>((await this.ref(groupId, dayIndex).get()).data());
  }

  async replaceAll(groupId: string, cells: Cell[]): Promise<void> {
    const batch = this.db.batch();
    const existing = await this.db.collection(`groups/${groupId}/cells`).get();
    existing.docs.forEach((doc) => batch.delete(doc.ref));
    cells.forEach((cell) => batch.set(this.ref(groupId, cell.dayIndex), toStore(cell)));
    await batch.commit();
  }

  async transition(
    groupId: string,
    dayIndex: number,
    expected: CellState,
    patch: Partial<Omit<Cell, 'groupId' | 'dayIndex'>>,
    options?: { absent?: keyof Cell },
  ): Promise<boolean> {
    return this.db.runTransaction(async (tx) => {
      const ref = this.ref(groupId, dayIndex);
      const current = fromStore<Cell>((await tx.get(ref)).data());
      if (!current || current.state !== expected || (options?.absent && current[options.absent] !== undefined)) {
        return false;
      }
      tx.update(ref, toPatch(patch));
      return true;
    });
  }

  async castVote(
    groupId: string,
    dayIndex: number,
    memberId: string,
    option: number,
    now: Date,
  ): Promise<'cast' | 'closed'> {
    return this.db.runTransaction(async (tx) => {
      const ref = this.ref(groupId, dayIndex);
      const current = fromStore<Cell>((await tx.get(ref)).data());
      if (current?.state !== 'voting' || !current.vote || current.vote.deadlineAt.getTime() <= now.getTime()) {
        return 'closed';
      }
      // One field per voter, so parallel ballots never overwrite each other's.
      tx.update(ref, new FieldPath('vote', 'ballots', memberId), option);
      return 'cast';
    });
  }

  async openBySpin(
    groupId: string,
    day: number,
    expected: CellState,
    winnerDay: number,
    patch: Partial<Omit<Cell, 'groupId' | 'dayIndex' | 'task'>>,
  ): Promise<'won' | 'lost' | 'retry'> {
    return this.db.runTransaction(async (tx) => {
      const dayRef = this.ref(groupId, day);
      const winnerRef = this.ref(groupId, winnerDay);
      const [daySnap, winnerSnap] = await Promise.all([
        tx.get(dayRef),
        winnerDay === day ? undefined : tx.get(winnerRef),
      ]);
      const current = fromStore<Cell>(daySnap.data());
      if (!current || current.state !== expected) {
        return 'lost';
      }
      const winner = winnerSnap ? fromStore<Cell>(winnerSnap.data()) : current;
      if (!winner || (winnerDay !== day && winner.state !== 'closed')) {
        return 'retry';
      }
      tx.update(dayRef, toPatch({ ...patch, task: winner.task }));
      if (winnerDay !== day) {
        tx.update(winnerRef, toPatch({ task: current.task }));
      }
      return 'won';
    });
  }

  async swapTasks(
    groupId: string,
    a: number,
    b: number,
    onlyIf: (cellA: Cell, cellB: Cell) => boolean,
  ): Promise<boolean> {
    return this.db.runTransaction(async (tx) => {
      const refA = this.ref(groupId, a);
      const refB = this.ref(groupId, b);
      const [first, second] = (await Promise.all([tx.get(refA), tx.get(refB)])).map((snap) =>
        fromStore<Cell>(snap.data()),
      );
      if (!first || !second || !onlyIf(first, second)) {
        return false;
      }
      tx.update(refA, toPatch({ task: second.task }));
      tx.update(refB, toPatch({ task: first.task }));
      return true;
    });
  }

  async markRevealed(groupId: string, dayIndex: number, at: Date): Promise<boolean> {
    return this.db.runTransaction(async (tx) => {
      const ref = this.ref(groupId, dayIndex);
      const current = fromStore<Cell>((await tx.get(ref)).data());
      if (!current || current.revealedAt) {
        return false;
      }
      tx.update(ref, toPatch({ revealedAt: at }));
      return true;
    });
  }
}

const dayId = (dayIndex: number): string => String(dayIndex).padStart(2, '0');

class FirestoreSubmissions implements SubmissionRepository {
  constructor(private readonly db: Firestore) {}

  private ref(groupId: string, dayIndex: number, memberId: string) {
    return this.db.doc(`groups/${groupId}/cells/${dayId(dayIndex)}/submissions/${memberId}`);
  }

  async get(groupId: string, dayIndex: number, memberId: string): Promise<Submission | undefined> {
    return fromStore<Submission>((await this.ref(groupId, dayIndex, memberId).get()).data());
  }

  async listDay(groupId: string, dayIndex: number): Promise<Submission[]> {
    const found = await this.db.collection(`groups/${groupId}/cells/${dayId(dayIndex)}/submissions`).get();
    return found.docs.map((doc) => fromStore<Submission>(doc.data()) as Submission);
  }

  async setHideFromFinal(groupId: string, dayIndex: number, memberId: string, hidden: boolean): Promise<boolean> {
    try {
      await this.ref(groupId, dayIndex, memberId).update({ hideFromFinal: hidden });
      return true;
    } catch (error) {
      // NOT_FOUND: there is no such photo.
      if ((error as { code?: number }).code === 5) {
        return false;
      }
      throw error;
    }
  }

  async setCaption(
    groupId: string,
    dayIndex: number,
    memberId: string,
    version: string,
    caption: string | undefined,
  ): Promise<'ok' | 'mismatch' | 'missing'> {
    return this.db.runTransaction(async (tx) => {
      const ref = this.ref(groupId, dayIndex, memberId);
      const current = fromStore<Submission>((await tx.get(ref)).data());
      if (!current) {
        return 'missing';
      }
      if (current.version !== version) {
        return 'mismatch';
      }
      tx.update(ref, toPatch({ caption }));
      return 'ok';
    });
  }

  async recordView(groupId: string, dayIndex: number, memberId: string, viewerId: string, at: Date): Promise<void> {
    await this.db.runTransaction(async (tx) => {
      const ref = this.ref(groupId, dayIndex, memberId);
      const current = fromStore<Submission>((await tx.get(ref)).data());
      if (current && !current.viewers?.[viewerId]) {
        tx.update(ref, new FieldPath('viewers', viewerId), at);
      }
    });
  }

  async listByGroup(groupId: string, days: number): Promise<Submission[]> {
    const perDay = await Promise.all(Array.from({ length: Math.max(days, 0) }, (_, day) => this.listDay(groupId, day)));
    return perDay.flat();
  }

  async listMember(groupId: string, memberId: string, days: number): Promise<Submission[]> {
    if (days <= 0) {
      return [];
    }
    const refs = Array.from({ length: days }, (_, day) => this.ref(groupId, day, memberId));
    const snaps = await this.db.getAll(...refs);
    return snaps.filter((snap) => snap.exists).map((snap) => fromStore<Submission>(snap.data()) as Submission);
  }

  async put(submission: Submission, expectedVersion: string | null): Promise<'created' | 'replaced' | 'conflict'> {
    return this.db.runTransaction(async (tx) => {
      const ref = this.ref(submission.groupId, submission.dayIndex, submission.memberId);
      const current = fromStore<Submission>((await tx.get(ref)).data());
      if (expectedVersion === null ? current : current?.version !== expectedVersion || current.status === 'hidden') {
        return 'conflict';
      }
      tx.set(ref, toStore(submission));
      return current ? 'replaced' : 'created';
    });
  }

  async setStatus(
    groupId: string,
    dayIndex: number,
    memberId: string,
    status: Submission['status'],
    at: Date,
  ): Promise<boolean> {
    return this.db.runTransaction(async (tx) => {
      const ref = this.ref(groupId, dayIndex, memberId);
      if (!(await tx.get(ref)).exists) {
        return false;
      }
      tx.update(ref, toPatch({ status, hiddenAt: status === 'hidden' ? at : undefined }));
      return true;
    });
  }

  async delete(groupId: string, dayIndex: number, memberId: string): Promise<void> {
    await this.ref(groupId, dayIndex, memberId).delete();
  }
}

/** Firestore refuses a batch of more than 500 writes, so big deletions go in chunks. */
const deleteBatchSize = 450;

async function deleteAll(db: Firestore, docs: { ref: DocumentReference }[]): Promise<void> {
  const refs = [...new Map(docs.map((doc) => [doc.ref.path, doc.ref])).values()];
  for (let start = 0; start < refs.length; start += deleteBatchSize) {
    const batch = db.batch();
    refs.slice(start, start + deleteBatchSize).forEach((ref) => batch.delete(ref));
    await batch.commit();
  }
}

class FirestoreComments implements CommentRepository {
  constructor(private readonly db: Firestore) {}

  private collection(groupId: string) {
    return this.db.collection(`groups/${groupId}/comments`);
  }

  async add(comment: Comment): Promise<void> {
    await this.collection(comment.groupId).doc(comment.id).create(toStore(comment));
  }

  async get(groupId: string, id: string): Promise<Comment | undefined> {
    return fromStore<Comment>((await this.collection(groupId).doc(id).get()).data());
  }

  async listForPhoto(groupId: string, dayIndex: number, authorMemberId: string): Promise<Comment[]> {
    const found = await this.collection(groupId)
      .where('dayIndex', '==', dayIndex)
      .where('authorMemberId', '==', authorMemberId)
      .get();
    return found.docs
      .map((doc) => fromStore<Comment>(doc.data()) as Comment)
      .sort((a, b) => a.createdAt.getTime() - b.createdAt.getTime() || (a.id < b.id ? -1 : 1));
  }

  async countsByGroup(groupId: string, excluding?: ReadonlySet<string>): Promise<Map<string, number>> {
    const counts = new Map<string, number>();
    // Only the keys and the writer are needed; the texts stay on the server.
    const found = await this.collection(groupId).select('dayIndex', 'authorMemberId', 'memberId').get();
    for (const doc of found.docs) {
      if (excluding?.has(doc.get('memberId') as string)) {
        continue;
      }
      const key = `${doc.get('dayIndex')}/${doc.get('authorMemberId')}`;
      counts.set(key, (counts.get(key) ?? 0) + 1);
    }
    return counts;
  }

  async updateText(groupId: string, id: string, text: string, editedAt: Date): Promise<boolean> {
    try {
      await this.collection(groupId).doc(id).update(toStore({ text, editedAt }));
      return true;
    } catch (error) {
      // gRPC NOT_FOUND: the comment was deleted between the check and the write.
      if ((error as { code?: number }).code === 5) {
        return false;
      }
      throw error;
    }
  }

  async delete(groupId: string, id: string): Promise<void> {
    await this.collection(groupId).doc(id).delete();
  }

  async deleteForPhoto(groupId: string, dayIndex: number, authorMemberId: string): Promise<void> {
    const found = await this.collection(groupId)
      .where('dayIndex', '==', dayIndex)
      .where('authorMemberId', '==', authorMemberId)
      .get();
    await deleteAll(this.db, found.docs);
  }

  async deleteInvolving(groupId: string, memberId: string): Promise<void> {
    const [under, written] = await Promise.all([
      this.collection(groupId).where('authorMemberId', '==', memberId).get(),
      this.collection(groupId).where('memberId', '==', memberId).get(),
    ]);
    await deleteAll(this.db, [...under.docs, ...written.docs]);
  }
}

class FirestoreNotifications implements NotificationRepository {
  constructor(private readonly db: Firestore) {}

  private collection(groupId: string) {
    return this.db.collection(`groups/${groupId}/notifications`);
  }

  async addOnce(notification: Notification): Promise<boolean> {
    try {
      await this.collection(notification.groupId).doc(notification.id).create(toStore(notification));
      return true;
    } catch (error) {
      if ((error as { code?: number }).code === 6) {
        return false;
      }
      throw error;
    }
  }

  async put(notification: Notification): Promise<void> {
    await this.collection(notification.groupId).doc(notification.id).set(toStore(notification));
  }

  async get(groupId: string, id: string): Promise<Notification | undefined> {
    return fromStore<Notification>((await this.collection(groupId).doc(id).get()).data());
  }

  async markPushed(groupId: string, id: string, at: Date): Promise<void> {
    try {
      await this.collection(groupId)
        .doc(id)
        .update({ pushedAt: Timestamp.fromDate(at) });
    } catch (error) {
      // The entry was trimmed or removed meanwhile.
      if ((error as { code?: number }).code !== 5) {
        throw error;
      }
    }
  }

  async list(groupId: string, memberId: string, limit: number): Promise<Notification[]> {
    return (await this.all(groupId, memberId)).slice(0, limit);
  }

  async markRead(groupId: string, memberId: string, ids: string[] | undefined, at: Date): Promise<number> {
    const unread = (await this.all(groupId, memberId)).filter((n) => !n.readAt && (!ids || ids.includes(n.id)));
    for (let start = 0; start < unread.length; start += deleteBatchSize) {
      const batch = this.db.batch();
      for (const n of unread.slice(start, start + deleteBatchSize)) {
        batch.update(this.collection(groupId).doc(n.id), { readAt: Timestamp.fromDate(at) });
      }
      await batch.commit();
    }
    return unread.length;
  }

  async trim(groupId: string, memberId: string, keep: number): Promise<void> {
    const extra = (await this.all(groupId, memberId)).slice(keep);
    await deleteAll(
      this.db,
      extra.map((n) => ({ ref: this.collection(groupId).doc(n.id) })),
    );
  }

  async deleteInvolving(groupId: string, memberId: string): Promise<void> {
    const [to, by] = await Promise.all([
      this.collection(groupId).where('memberId', '==', memberId).get(),
      this.collection(groupId).where('actorMemberId', '==', memberId).get(),
    ]);
    await deleteAll(this.db, [...to.docs, ...by.docs]);
  }

  // The list is capped per member, so it is sorted here instead of needing a composite index.
  private async all(groupId: string, memberId: string): Promise<Notification[]> {
    const found = await this.collection(groupId).where('memberId', '==', memberId).get();
    return found.docs
      .map((doc) => fromStore<Notification>(doc.data()) as Notification)
      .sort((a, b) => b.createdAt.getTime() - a.createdAt.getTime() || (a.id < b.id ? 1 : -1));
  }
}

class FirestoreLikes implements LikeRepository {
  constructor(private readonly db: Firestore) {}

  private collection(groupId: string) {
    return this.db.collection(`groups/${groupId}/likes`);
  }

  private id = (dayIndex: number, author: string, liker: string): string => `${dayId(dayIndex)}_${author}_${liker}`;

  async add(like: Like): Promise<boolean> {
    return this.db.runTransaction(async (tx) => {
      const ref = this.collection(like.groupId).doc(this.id(like.dayIndex, like.authorMemberId, like.likerMemberId));
      if ((await tx.get(ref)).exists) {
        return false;
      }
      tx.create(ref, toStore(like));
      return true;
    });
  }

  async remove(groupId: string, dayIndex: number, authorMemberId: string, likerMemberId: string): Promise<boolean> {
    return this.db.runTransaction(async (tx) => {
      const ref = this.collection(groupId).doc(this.id(dayIndex, authorMemberId, likerMemberId));
      if (!(await tx.get(ref)).exists) {
        return false;
      }
      tx.delete(ref);
      return true;
    });
  }

  async listByGroup(groupId: string): Promise<Like[]> {
    const found = await this.collection(groupId).get();
    return found.docs.map((doc) => fromStore<Like>(doc.data()) as Like);
  }

  async listByDay(groupId: string, dayIndex: number): Promise<Like[]> {
    const found = await this.collection(groupId).where('dayIndex', '==', dayIndex).get();
    return found.docs.map((doc) => fromStore<Like>(doc.data()) as Like);
  }

  async deleteForPhoto(groupId: string, dayIndex: number, authorMemberId: string): Promise<void> {
    const found = await this.collection(groupId)
      .where('dayIndex', '==', dayIndex)
      .where('authorMemberId', '==', authorMemberId)
      .get();
    await deleteAll(this.db, found.docs);
  }

  async deleteInvolving(groupId: string, memberId: string): Promise<void> {
    const [received, given] = await Promise.all([
      this.collection(groupId).where('authorMemberId', '==', memberId).get(),
      this.collection(groupId).where('likerMemberId', '==', memberId).get(),
    ]);
    await deleteAll(this.db, [...received.docs, ...given.docs]);
  }
}

class FirestoreComplaints implements ComplaintRepository {
  constructor(private readonly db: Firestore) {}

  private collection(groupId: string) {
    return this.db.collection(`groups/${groupId}/complaints`);
  }

  async add(complaint: Complaint): Promise<boolean> {
    return this.db.runTransaction(async (tx) => {
      const ref = this.collection(complaint.groupId).doc(complaint.id);
      const existing = fromStore<Complaint>((await tx.get(ref)).data());
      if (existing?.status === 'open') {
        return false;
      }
      // A complaint closed earlier counts again when the same person complains anew.
      tx.set(ref, toStore(complaint));
      return true;
    });
  }

  async listOpen(groupId: string): Promise<Complaint[]> {
    const found = await this.collection(groupId).where('status', '==', 'open').get();
    return found.docs.map((doc) => fromStore<Complaint>(doc.data()) as Complaint);
  }

  async openCount(groupId: string, dayIndex: number, authorMemberId: string): Promise<number> {
    return (await this.listOpen(groupId)).filter((c) => c.dayIndex === dayIndex && c.authorMemberId === authorMemberId)
      .length;
  }

  async resolve(groupId: string, dayIndex: number, authorMemberId: string, at: Date): Promise<number> {
    const found = await this.collection(groupId).where('status', '==', 'open').get();
    const matching = found.docs.filter((doc) => {
      const c = doc.data();
      return c.dayIndex === dayIndex && c.authorMemberId === authorMemberId;
    });
    const batch = this.db.batch();
    matching.forEach((doc) => batch.update(doc.ref, toPatch({ status: 'resolved', resolvedAt: at })));
    await batch.commit();
    return matching.length;
  }

  async deleteInvolving(groupId: string, memberId: string): Promise<void> {
    const [against, by] = await Promise.all([
      this.collection(groupId).where('authorMemberId', '==', memberId).get(),
      this.collection(groupId).where('complainerMemberId', '==', memberId).get(),
    ]);
    await deleteAll(this.db, [...against.docs, ...by.docs]);
  }
}

class FirestoreReports implements ReportRepository {
  constructor(private readonly db: Firestore) {}

  private collection(groupId: string) {
    return this.db.collection(`groups/${groupId}/reports`);
  }

  async add(report: Report): Promise<boolean> {
    return this.db.runTransaction(async (tx) => {
      const ref = this.collection(report.groupId).doc(report.id);
      if (fromStore<Report>((await tx.get(ref)).data())?.status === 'open') {
        return false;
      }
      tx.set(ref, toStore(report));
      return true;
    });
  }

  async listOpen(groupId: string): Promise<Report[]> {
    const found = await this.collection(groupId).where('status', '==', 'open').get();
    return found.docs.map((doc) => fromStore<Report>(doc.data()) as Report);
  }

  async resolveComment(groupId: string, commentId: string, at: Date): Promise<number> {
    return this.close(groupId, at, (r) => r.target === 'comment' && r.commentId === commentId);
  }

  async resolveMember(groupId: string, memberId: string, at: Date): Promise<number> {
    return this.close(groupId, at, (r) => r.target === 'member' && r.targetMemberId === memberId);
  }

  async deleteInvolving(groupId: string, memberId: string): Promise<void> {
    const [against, by] = await Promise.all([
      this.collection(groupId).where('targetMemberId', '==', memberId).get(),
      this.collection(groupId).where('reporterMemberId', '==', memberId).get(),
    ]);
    await deleteAll(this.db, [...against.docs, ...by.docs]);
  }

  // Open reports of a group are few, so filtering here needs no composite index.
  private async close(groupId: string, at: Date, matches: (r: Report) => boolean): Promise<number> {
    const found = await this.collection(groupId).where('status', '==', 'open').get();
    const matching = found.docs.filter((doc) => matches(fromStore<Report>(doc.data()) as Report));
    const batch = this.db.batch();
    matching.forEach((doc) => batch.update(doc.ref, toPatch({ status: 'resolved', resolvedAt: at })));
    await batch.commit();
    return matching.length;
  }
}

class FirestoreSanta implements SantaRepository {
  constructor(private readonly db: Firestore) {}

  private collection(groupId: string) {
    return this.db.collection(`groups/${groupId}/santa`);
  }

  async get(groupId: string, memberId: string): Promise<SantaEntry | undefined> {
    return fromStore<SantaEntry>((await this.collection(groupId).doc(memberId).get()).data());
  }

  async list(groupId: string): Promise<SantaEntry[]> {
    return (await this.collection(groupId).get()).docs.map((doc) => fromStore<SantaEntry>(doc.data()) as SantaEntry);
  }

  async put(entry: SantaEntry): Promise<void> {
    await this.collection(entry.groupId).doc(entry.memberId).set(toStore(entry));
  }

  async change(
    groupId: string,
    memberId: string,
    mutate: (current: SantaEntry | undefined, drawnAt: Date | undefined) => SantaEntry | null | undefined,
  ): Promise<SantaEntry | undefined> {
    return this.db.runTransaction(async (tx) => {
      const ref = this.collection(groupId).doc(memberId);
      const [group, doc] = await Promise.all([tx.get(this.db.doc(`groups/${groupId}`)), tx.get(ref)]);
      const santa = fromStore<Group>(group.data())?.santa;
      const current = fromStore<SantaEntry>(doc.data());
      const next = mutate(current, santa?.drawnAt);
      if (next === null) {
        tx.delete(ref);
        return undefined;
      }
      if (next !== undefined) {
        tx.set(ref, toStore(next));
        return next;
      }
      return current;
    });
  }

  async delete(groupId: string, memberId: string): Promise<void> {
    await this.collection(groupId).doc(memberId).delete();
  }

  async deleteAll(groupId: string): Promise<void> {
    await this.db.recursiveDelete(this.collection(groupId));
  }

  async assign(groupId: string, pairs: Map<string, string>, drawnAt: Date): Promise<boolean> {
    return this.db.runTransaction(async (tx) => {
      const groupRef = this.db.doc(`groups/${groupId}`);
      const refs = [...pairs.keys()].map((giver) => this.collection(groupId).doc(giver));
      const [group, ...entries] = await Promise.all([tx.get(groupRef), ...refs.map((ref) => tx.get(ref))]);
      const santa = group.data()?.santa as Record<string, unknown> | undefined;
      if (!santa || santa.drawnAt || entries.some((entry) => !entry.exists)) {
        return false;
      }
      tx.update(groupRef, { 'santa.drawnAt': Timestamp.fromDate(drawnAt) });
      refs.forEach((ref, index) => tx.update(ref, { receiverMemberId: [...pairs.values()][index] }));
      return true;
    });
  }
}

export function createFirestoreRepositories(db: Firestore): {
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
  return {
    santa: new FirestoreSanta(db),
    comments: new FirestoreComments(db),
    notifications: new FirestoreNotifications(db),
    likes: new FirestoreLikes(db),
    submissions: new FirestoreSubmissions(db),
    complaints: new FirestoreComplaints(db),
    reports: new FirestoreReports(db),
    cells: new FirestoreCells(db),
    organizers: new FirestoreOrganizers(db),
    sessions: new FirestoreSessions(db),
    groups: new FirestoreGroups(db),
    members: new FirestoreMembers(db),
  };
}
