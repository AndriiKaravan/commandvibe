import { JokerUse, SpendResult } from './jokers';
import {
  Cell,
  CellState,
  Comment,
  GameSummary,
  Notification,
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
  PersonalInvite,
  SantaEntry,
  SantaSettings,
  ChatWebhook,
} from './models';

/** Thrown by [MemberRepository.createUnique] when the name is taken in the group. */
export class NameTakenError extends Error {
  constructor() {
    super('name_taken');
    this.name = 'NameTakenError';
  }
}

/** Thrown by [MemberRepository] writes when the Telegram account is bound to another member of the group. */
export class TelegramTakenError extends Error {
  constructor() {
    super('telegram_taken');
    this.name = 'TelegramTakenError';
  }
}

/** Thrown by [MemberRepository.update] when the Google or Apple account is linked to another member of the group. */
export class AccountTakenError extends Error {
  constructor() {
    super('account_taken');
    this.name = 'AccountTakenError';
  }
}

export const maxGameSummaries = 10;

/** The summaries after saving [summary]: one per group, newest first, at most [maxGameSummaries]. */
export function nextGameSummaries(current: GameSummary[] | undefined, summary: GameSummary): GameSummary[] {
  return [summary, ...(current ?? []).filter((item) => item.groupId !== summary.groupId)]
    .sort((a, b) => b.finishedAt.getTime() - a.finishedAt.getTime())
    .slice(0, maxGameSummaries);
}

export interface OrganizerRepository {
  /** Creates or updates the organizer; fields left out are kept. */
  upsert(organizer: Organizer): Promise<void>;
  /** Stores the numbers of one finished game, one per group, keeping the newest [maxGameSummaries]. */
  saveGameSummary(uid: string, summary: GameSummary): Promise<void>;
  get(uid: string): Promise<Organizer | undefined>;
  delete(uid: string): Promise<void>;
}

export interface SessionRepository {
  create(session: Session): Promise<void>;
  get(id: string): Promise<Session | undefined>;
  update(id: string, patch: Partial<Omit<Session, 'id'>>): Promise<void>;
  /**
   * Replaces the refresh hash only if it still equals [expectedHash]; false when the
   * session is gone, revoked or the hash already moved on (a reuse or a lost race).
   */
  rotateRefresh(id: string, expectedHash: string, nextHash: string): Promise<boolean>;
  /** Revokes every open session of the subject (organizer uid or member id). */
  revokeAllFor(subjectId: string, at: Date): Promise<void>;
  /** Removes every session record of the subject, device info included; for erased people. */
  deleteAllFor(subjectId: string): Promise<void>;
}

export interface GroupRepository {
  create(group: Group): Promise<void>;
  get(id: string): Promise<Group | undefined>;
  update(id: string, patch: Partial<Omit<Group, 'id'>>): Promise<void>;
  /** Atomic compare-and-set of the status: true only for the call that changed it. */
  setStatus(id: string, expected: GroupStatus, next: GroupStatus): Promise<boolean>;
  /** Groups that have a game and whose status is one of [statuses]; the Scheduler tick walks these. */
  listWithGame(statuses: GroupStatus[]): Promise<Group[]>;
  /** Groups owned by [ownerUid], in no particular order. */
  listByOwner(ownerUid: string): Promise<Group[]>;
  /** Group whose current invite has this hash, closed or not. */
  findByInviteHash(hash: string): Promise<Group | undefined>;
  /** Groups whose requested deletion is due at [now]. */
  listDeletionDue(now: Date): Promise<Group[]>;
  /**
   * Links [chatId] if the group's pending code has [secretHash] and is still valid at [now], and spends
   * the code in the same step; true only for the one call that did it.
   */
  consumeTelegramLink(id: string, secretHash: string, chatId: string, now: Date): Promise<boolean>;
  /** Groups whose held chat messages are due at [now]. */
  addPersonalInvites(groupId: string, invites: PersonalInvite[]): Promise<void>;
  getPersonalInvite(groupId: string, codeHash: string): Promise<PersonalInvite | undefined>;
  /** False when someone already joined with this invite. */
  usePersonalInvite(groupId: string, codeHash: string, memberId: string): Promise<boolean>;
  listPersonalInvites(groupId: string): Promise<PersonalInvite[]>;
  /**
   * Replaces the group's Santa settings with what [mutate] returns, read and written in one atomic step so a
   * draw landing meanwhile is not overwritten; `undefined` changes nothing. True when it wrote.
   */
  changeSanta(
    groupId: string,
    mutate: (current: SantaSettings | undefined) => SantaSettings | undefined,
  ): Promise<boolean>;
  /** Drops the invite [memberId] joined with: it holds the real name the organizer typed. */
  forgetPersonalInvitesOf(groupId: string, memberId: string): Promise<void>;
  /** Groups whose Secret Santa draw date came and that are neither drawn nor marked too few. */
  listSantaDue(now: Date): Promise<Group[]>;
  /** Groups whose retention check is due by [now]. */
  listRetentionDue(now: Date): Promise<Group[]>;
  listChatDue(now: Date): Promise<Group[]>;
  /**
   * Replaces the group's webhook with what [mutate] returns, read and written in one atomic step, so a
   * send that took a while never brings back a link the organizer removed or replaced meanwhile.
   * `undefined` changes nothing; `{ hook: undefined, lostAt }` turns it off. True when it wrote.
   */
  changeChatWebhook(
    groupId: string,
    mutate: (current: ChatWebhook | undefined) => { hook: ChatWebhook | undefined; lostAt?: Date } | undefined,
  ): Promise<boolean>;
  /** Groups whose webhook news waits for [now] or earlier. */
  listWebhookDue(now: Date): Promise<Group[]>;
  /** Removes the group and everything stored under it; deleting a missing group is a no-op. */
  delete(id: string): Promise<void>;
}

export interface CellRepository {
  /** Cells of the group ordered by day. */
  list(groupId: string): Promise<Cell[]>;
  get(groupId: string, dayIndex: number): Promise<Cell | undefined>;
  /** Drops every cell of the group and stores [cells] instead. */
  replaceAll(groupId: string, cells: Cell[]): Promise<void>;
  /**
   * Atomic compare-and-set: applies [patch] only while the cell is still in [expected] and, with
   * [options.absent], while that field is still unset. A key patched with `undefined` is cleared.
   * Returns whether this call won.
   */
  transition(
    groupId: string,
    dayIndex: number,
    expected: CellState,
    patch: Partial<Omit<Cell, 'groupId' | 'dayIndex'>>,
    options?: { absent?: keyof Cell },
  ): Promise<boolean>;
  /**
   * Opens [day] through the roulette in one atomic step: applies [patch], and the task behind the winning
   * door [winnerDay] moves to [day] while [day]'s old task takes its place.
   * `lost` — [day] is no longer in [expected]; `retry` — the winning door has opened meanwhile, spin again; nothing changed in both.
   */
  openBySpin(
    groupId: string,
    day: number,
    expected: CellState,
    winnerDay: number,
    patch: Partial<Omit<Cell, 'groupId' | 'dayIndex' | 'task'>>,
  ): Promise<'won' | 'lost' | 'retry'>;
  /** Atomically swaps the tasks of two days when [onlyIf] accepts their current state. */
  swapTasks(groupId: string, a: number, b: number, onlyIf: (cellA: Cell, cellB: Cell) => boolean): Promise<boolean>;
  /** Records one voter's card while the day is voting and before its deadline; a later ballot replaces theirs. */
  castVote(groupId: string, dayIndex: number, memberId: string, option: number, now: Date): Promise<'cast' | 'closed'>;
  /** Compare-and-set: stamps `revealedAt` only while it is empty; true only for the winning call. */
  markRevealed(groupId: string, dayIndex: number, at: Date): Promise<boolean>;
}

export interface SubmissionRepository {
  get(groupId: string, dayIndex: number, memberId: string): Promise<Submission | undefined>;
  listDay(groupId: string, dayIndex: number): Promise<Submission[]>;
  /** Submissions of every member over days `0..days-1`. */
  listByGroup(groupId: string, days: number): Promise<Submission[]>;
  /** Submissions of the member over days `0..days-1`. */
  listMember(groupId: string, memberId: string, days: number): Promise<Submission[]>;
  /**
   * Transaction: `null` creates only when absent; a version string replaces only while the stored version is the same.
   */
  put(submission: Submission, expectedVersion: string | null): Promise<'created' | 'replaced' | 'conflict'>;
  /** False when there is no such submission. Hiding stamps `hiddenAt`, restoring clears it. */
  setStatus(
    groupId: string,
    dayIndex: number,
    memberId: string,
    status: Submission['status'],
    at: Date,
  ): Promise<boolean>;
  delete(groupId: string, dayIndex: number, memberId: string): Promise<void>;
  /** Sets whether the author keeps the photo out of the final; false when there is no such photo. */
  setHideFromFinal(groupId: string, dayIndex: number, memberId: string, hidden: boolean): Promise<boolean>;
  /** Sets or, with undefined, removes the caption of the photo whose version is [version]. */
  setCaption(
    groupId: string,
    dayIndex: number,
    memberId: string,
    version: string,
    caption: string | undefined,
  ): Promise<'ok' | 'mismatch' | 'missing'>;
  /** Notes that [viewerId] opened the photo; the first time is kept, a photo that is gone is ignored. */
  recordView(groupId: string, dayIndex: number, memberId: string, viewerId: string, at: Date): Promise<void>;
}

export interface CommentRepository {
  add(comment: Comment): Promise<void>;
  get(groupId: string, id: string): Promise<Comment | undefined>;
  /** Oldest first. */
  listForPhoto(groupId: string, dayIndex: number, authorMemberId: string): Promise<Comment[]>;
  /** Comments per photo of the group, keyed `${dayIndex}/${authorMemberId}`, without those [excluding] wrote. */
  countsByGroup(groupId: string, excluding?: ReadonlySet<string>): Promise<Map<string, number>>;
  /** Replaces the text of a comment and records when; false when the comment is already gone. */
  updateText(groupId: string, id: string, text: string, editedAt: Date): Promise<boolean>;
  delete(groupId: string, id: string): Promise<void>;
  deleteForPhoto(groupId: string, dayIndex: number, authorMemberId: string): Promise<void>;
  /** Removes comments written by and left under the photos of the member. */
  deleteInvolving(groupId: string, memberId: string): Promise<void>;
}

export interface SantaRepository {
  get(groupId: string, memberId: string): Promise<SantaEntry | undefined>;
  list(groupId: string): Promise<SantaEntry[]>;
  /** Creates or replaces the member's entry. */
  put(entry: SantaEntry): Promise<void>;
  /**
   * Reads the member's entry and the group's draw time and writes what [mutate] returns, in one atomic
   * step: an entry replaces it, `null` deletes it, `undefined` leaves it. [mutate] may run more than once
   * and may throw to refuse. Returns the entry as left.
   */
  change(
    groupId: string,
    memberId: string,
    mutate: (current: SantaEntry | undefined, drawnAt: Date | undefined) => SantaEntry | null | undefined,
  ): Promise<SantaEntry | undefined>;
  delete(groupId: string, memberId: string): Promise<void>;
  deleteAll(groupId: string): Promise<void>;
  /**
   * Writes every giver's receiver and the group's `santa.drawnAt` together. False, writing nothing,
   * when the group was already drawn or a giver is no longer in.
   */
  assign(groupId: string, pairs: Map<string, string>, drawnAt: Date): Promise<boolean>;
}

export interface NotificationRepository {
  /** False when an entry with this id already exists. */
  addOnce(notification: Notification): Promise<boolean>;
  /** Creates or replaces the entry. */
  put(notification: Notification): Promise<void>;
  get(groupId: string, id: string): Promise<Notification | undefined>;
  /** Stamps a push on the entry without touching its other fields (a read may have happened meanwhile). */
  markPushed(groupId: string, id: string, at: Date): Promise<void>;
  /** Newest first. */
  list(groupId: string, memberId: string, limit: number): Promise<Notification[]>;
  /** Marks the given entries (all when [ids] is omitted) as read; returns how many changed. */
  markRead(groupId: string, memberId: string, ids: string[] | undefined, at: Date): Promise<number>;
  /** Keeps the [keep] newest entries of the member. */
  trim(groupId: string, memberId: string, keep: number): Promise<void>;
  /** Removes entries addressed to or caused by the member. */
  deleteInvolving(groupId: string, memberId: string): Promise<void>;
}

export interface LikeRepository {
  /** False when this person already likes the photo. */
  add(like: Like): Promise<boolean>;
  /** False when there was no such like. */
  remove(groupId: string, dayIndex: number, authorMemberId: string, likerMemberId: string): Promise<boolean>;
  listByGroup(groupId: string): Promise<Like[]>;
  listByDay(groupId: string, dayIndex: number): Promise<Like[]>;
  deleteForPhoto(groupId: string, dayIndex: number, authorMemberId: string): Promise<void>;
  /** Removes likes given by and received by the member. */
  deleteInvolving(groupId: string, memberId: string): Promise<void>;
}

export interface ComplaintRepository {
  /** False when this complainer has already complained about this photo. */
  add(complaint: Complaint): Promise<boolean>;
  listOpen(groupId: string): Promise<Complaint[]>;
  openCount(groupId: string, dayIndex: number, authorMemberId: string): Promise<number>;
  /** Closes the open complaints of one photo; returns how many were closed. */
  resolve(groupId: string, dayIndex: number, authorMemberId: string, at: Date): Promise<number>;
  /** Removes complaints filed by or against the member. */
  deleteInvolving(groupId: string, memberId: string): Promise<void>;
}

export interface ReportRepository {
  /** False while this reporter's report about the same target is still open. */
  add(report: Report): Promise<boolean>;
  listOpen(groupId: string): Promise<Report[]>;
  /** Closes the open reports of one comment; returns how many were closed. */
  resolveComment(groupId: string, commentId: string, at: Date): Promise<number>;
  /** Closes the open block reports against one member; returns how many were closed. */
  resolveMember(groupId: string, memberId: string, at: Date): Promise<number>;
  /** Removes reports filed by or against the member. */
  deleteInvolving(groupId: string, memberId: string): Promise<void>;
}

/** Result of reserving one PIN attempt before the (slow) hash check. */
export type PinAttempt =
  { kind: 'attempt'; attempt: number; pinHash: string | undefined } | { kind: 'locked'; lockedUntil: Date };

export interface MemberRepository {
  /**
   * Atomically counts one PIN attempt: refuses while locked, starts a fresh
   * series after an expired lock, and sets the lock on attempt [max].
   * Parallel callers therefore get at most [max] attempts.
   */
  reservePinAttempt(groupId: string, id: string, now: Date, max: number, lockMs: number): Promise<PinAttempt>;
  /** Creates the member atomically with its name reservation. */
  createUnique(member: Member): Promise<Member>;
  get(groupId: string, id: string): Promise<Member | undefined>;
  findByName(groupId: string, nameKey: string): Promise<Member | undefined>;
  list(groupId: string): Promise<Member[]>;
  /** A renamed member keeps its old name until the new one is reserved; throws [NameTakenError]. */
  update(groupId: string, id: string, patch: Partial<Omit<Member, 'id' | 'groupId'>>): Promise<void>;
  secrets(groupId: string, id: string): Promise<MemberSecrets>;
  updateSecrets(groupId: string, id: string, patch: Partial<MemberSecrets>): Promise<void>;
  /** Atomically spends one joker on a day, given what the member [earned]; one joker per day. */
  spendJoker(groupId: string, id: string, earned: number, use: JokerUse): Promise<SpendResult>;
  /** Atomically moves one unspent joker from [from] to [to]. */
  giftJoker(groupId: string, from: string, to: string, earnedFrom: number): Promise<'given' | 'none'>;
  /** Forgets every member of the group with their secrets and name reservations. */
  deleteAll(groupId: string): Promise<void>;
  /** Whether a member of any group who was not removed still signs in with the Google or Apple account [uid]. */
  accountInUse(uid: string): Promise<boolean>;
  /** Every membership, in any group, that this Google or Apple account is linked to. */
  listByAccount(uid: string): Promise<Member[]>;
}

export const CELLS = Symbol('CellRepository');
export const ORGANIZERS = Symbol('OrganizerRepository');
export const SESSIONS = Symbol('SessionRepository');
export const GROUPS = Symbol('GroupRepository');
export const MEMBERS = Symbol('MemberRepository');
export const SUBMISSIONS = Symbol('SubmissionRepository');
export const COMPLAINTS = Symbol('ComplaintRepository');
export const REPORTS = Symbol('ReportRepository');
export const LIKES = Symbol('LikeRepository');
export const COMMENTS = Symbol('CommentRepository');
export const SANTA = Symbol('SantaRepository');
export const NOTIFICATIONS = Symbol('NotificationRepository');
