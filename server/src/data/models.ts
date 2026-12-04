/** Stored data shapes (design section 12); the client never sees them directly. */
import type { Category } from '../content/task-catalog.model';
import type { Pack } from '../content/task-packs.data';

export interface Organizer {
  uid: string;
  email: string;
  /** Name from the sign-in provider; the default name when the organizer plays too. */
  displayName?: string;
  /** Numbers of finished games, newest first; outlive the erased groups for the next game's comparison. */
  gameSummaries?: GameSummary[];
  createdAt: Date;
}

/** One finished game in group numbers only; nothing about a person. */
export interface GameSummary {
  groupId: string;
  groupName: string;
  finishedAt: Date;
  days: number;
  active: number;
  playedShare: number;
  averageShare: number;
  photos: number;
}

export type SubjectKind = 'organizer' | 'member';

export interface SessionSubject {
  kind: SubjectKind;
  /** Organizer uid or member id. */
  id: string;
  /** Group of a member session. */
  groupId?: string;
}

export interface Session {
  id: string;
  subject: SessionSubject;
  refreshTokenHash: string;
  deviceInfo: string;
  createdAt: Date;
  revokedAt?: Date;
}

export interface GroupSettings {
  approveNew: boolean;
  memberLimit: number;
  likesCountOnly: boolean;
  departments: string[];
  /** Camera photos only: the apps hide the gallery and the server marks photos that break the rule. */
  cameraOnly?: boolean;
  /** Whether authors see who viewed their photos, not only how many; absent means yes. */
  viewerNames?: boolean;
  /** What the server writes in (pushes, the bot, the invite page); absent in groups made before it. */
  language?: Language;
}

export type Language = 'uk' | 'en';

/** The group's language; older groups are Ukrainian. */
export const languageOf = (group: Pick<Group, 'settings'> | undefined): Language =>
  group?.settings?.language === 'en' ? 'en' : 'uk';

export const defaultGroupSettings: GroupSettings = {
  approveNew: false,
  memberLimit: 50,
  likesCountOnly: false,
  departments: [],
};

/**
 * How a day's task is chosen (design 9). `meeting`: the organizer starts a people wheel, then the picked
 * player spins the doors; `relay`: yesterday's first finisher picks; `comeback`: the last in the rating picks;
 * `vote`: the group votes for one of three closed cards; `surprise`: the day opens at a hidden moment with
 * double points for two hours; `pairs`: players are paired to do the task together.
 */
export type GameMode = 'auto' | 'roulette' | 'meeting' | 'relay' | 'comeback' | 'vote' | 'surprise' | 'pairs';

/** How and when the group plays; set once by the organizer before the first day opens. */
export interface GameSettings {
  /** First day, YYYY-MM-DD in the group's time zone. */
  startDate: string;
  days: number;
  /** Local wall-clock time HH:mm at which each day opens. */
  openTime: string;
  mode: GameMode;
  categories: Category[];
  /** Seasonal pack whose tasks come first; absent means the base catalog alone. */
  pack?: Pack;
}

export type GroupStatus = 'draft' | 'active' | 'finished';

/** A sealed incoming-webhook link and the news still waiting to reach it. */
export interface ChatWebhook {
  kind: 'slack' | 'teams';
  /** The link, sealed with WEBHOOK_URL_KEY: it lets anyone post to the team's channel. */
  sealed: string;
  /** What the organizer sees of the link. */
  hint: string;
  /** Sends that failed in a row; the third turns the webhook off. */
  failures: number;
  /** News held over the quiet hours or waiting for a retry, sent in order at [sendAt]. */
  queue?: { sendAt: Date; items: { text: string; url: string; call?: string }[] };
}

export interface Group {
  id: string;
  ownerUid: string;
  name: string;
  timezone: string;
  status: GroupStatus;
  settings: GroupSettings;
  game?: GameSettings;
  inviteTokenHash: string;
  inviteClosed: boolean;
  /** How many times the invite link was made; with the server key it gives the link again. Missing on older groups. */
  inviteEpoch?: number;
  /** Who reset the invite link and when, newest last; organizer only. */
  inviteResets?: { at: Date; by: string }[];
  /** Telegram group chat the bot writes to; never sent to clients. */
  telegramChatId?: string;
  /** When the bot lost the linked chat (removed, or the chat is gone); cleared by a new link. */
  telegramLostAt?: Date;
  /** A pending `/connect` code: only its hash and expiry are kept. */
  telegramLink?: { secretHash: string; expiresAt: Date };
  /** Chat messages that fell into the quiet hours; sent together at [sendAt] (08:00 group time). */
  chatQueue?: { sendAt: Date; texts: string[] };
  /** The organizer's Slack or Teams incoming webhook; never sent to clients. */
  chatWebhook?: ChatWebhook;
  /** When the webhook was turned off after failing again and again; cleared by a new link. */
  chatWebhookLostAt?: Date;
  /** Set while the organizer's deletion waits out its grace period; the group is erased at [executeAt]. */
  deletion?: { requestedAt: Date; executeAt: Date };
  /** Which retention warnings the organizer already got, so each goes out once. */
  retention?: { reminded7?: Date; reminded1?: Date };
  /** Hash of the read-only big-screen link's secret; absent when no link is on. */
  screenSecretHash?: string;
  /** Prize names the organizer wrote; shown at once or kept for the final. */
  prizes?: Prizes;
  /** Secret Santa of the group, when the organizer turned it on. */
  santa?: SantaSettings;
  /** When retention must look at this group next; lets the tick query instead of scanning. */
  retentionCheckAt?: Date;
  /** The game the organizer started after this one with the same team; players join it from here. */
  nextGame?: { groupId: string; name: string };
  /** The finished game this one was started from; its [nextGame] is cleared when this group is erased. */
  repeatOf?: string;
  createdAt: Date;
}

export type MemberStatus = 'pending' | 'active' | 'removed';

export interface Member {
  id: string;
  groupId: string;
  displayName: string;
  /** Normalised name that must be unique inside the group. */
  nameKey: string;
  avatar?: string;
  department?: string;
  /** The member's private chat with the bot, for personal news; set by the member, never by others. */
  telegramDm?: { chatId: string; linkedAt: Date };
  /** A one-time link to that chat; only the secret's hash is kept. */
  telegramDmLink?: { secretHash: string; expiresAt: Date };
  /** Jokers that moved: spent on days, given away, received; the earned ones are recomputed from photos. */
  jokers?: { used: { dayIndex: number; kind: 'skip' | 'double' }[]; given: number; received: number };
  /** The day this member last nudged the others; one nudge a day. */
  nudgedDay?: number;
  status: MemberStatus;
  isOrganizer: boolean;
  /** Organizer uid when [isOrganizer]. */
  organizerUid?: string;
  /** Which notification categories the member wants; missing means all. */
  notify?: { tasks: boolean; social: boolean };
  /** Google or Apple account the member linked to sign in without the PIN; never sent to clients. */
  account?: { uid: string; provider: 'google' | 'apple'; linkedAt: Date };
  /** Members whose photos and comments this member chose not to see; never sent to other members. */
  blockedMemberIds?: string[];
  /** Telegram account bound at join through the Mini App; never shown to other members. */
  telegramUserId?: string;
  /** What the member agreed to when joining; absent for members who joined before consent was recorded. */
  consent?: { at: Date; version: string };
  createdAt: Date;
}

export interface MemberSecrets {
  pinHash?: string;
  pinFailures: number;
  lockedUntil?: Date;
}

export function nameKeyOf(displayName: string): string {
  return displayName.trim().replace(/\s+/g, ' ').toLocaleLowerCase('uk');
}

/** What a day asks for: a catalog task, or one the organizer wrote. */
export type TaskRef =
  | { kind: 'catalog'; taskId: string }
  | { kind: 'custom'; title: { uk: string; en?: string }; description: { uk: string; en?: string } };

export type CellState = 'closed' | 'picking' | 'voting' | 'open';

/** One roulette run; clients animate it from [startAt] so everyone sees the same wheel. */
export interface RouletteSpin {
  startAt: Date;
  durationMs: number;
  /** Day indexes around the wheel, in order. */
  doors: number[];
  winnerIndex: number;
  by: 'member' | 'game';
}

/** The meeting's people wheel: who was on it and who it stopped at. */
export interface MemberSpin {
  startAt: Date;
  durationMs: number;
  candidates: string[];
  winnerIndex: number;
}

/** One door of the calendar (design section 12: `cells/{cellId}`). */
export interface CellVote {
  options: number[];
  deadlineAt: Date;
  ballots: Record<string, number>;
  /** Set when the vote closed. */
  winnerIndex?: number;
}

export interface Cell {
  groupId: string;
  dayIndex: number;
  task: TaskRef;
  opensAt: Date;
  state: CellState;
  openedAt?: Date;
  /** Member who has to spin today's roulette. */
  pickerMemberId?: string;
  pickDeadlineAt?: Date;
  spin?: RouletteSpin;
  memberSpin?: MemberSpin;
  /** Pairs mode: who does the day's task together; drawn when the day opens. */
  pairs?: string[][];
  /** Surprise mode: the hidden moment the day opens; never sent to clients before it comes. */
  surpriseAt?: Date;
  /** Photos sent up to this moment get the base points twice (surprise days). */
  doubleUntil?: Date;
  /** Vote mode: three closed days as cards; `ballots` maps a voter to the index of their card. */
  vote?: CellVote;
  /** When the day's photos were announced; only dedupes the event, access follows the clock. */
  revealedAt?: Date;
}

export type UploadSource = 'camera' | 'gallery' | 'unknown';

/** A member's photo for one day (`groups/{g}/cells/{dd}/submissions/{memberId}`). */
export interface Submission {
  groupId: string;
  dayIndex: number;
  memberId: string;
  /** Changes on every upload, so older links and files stop matching. */
  version: string;
  photoPath: string;
  blurPath: string;
  width: number;
  height: number;
  /** First upload; later replacements keep it. */
  submittedAt: Date;
  updatedAt: Date;
  takenAt?: Date;
  source: UploadSource;
  /** `offRule`: the group took camera photos only, and this one came from the gallery or was taken earlier. */
  flags: { takenBefore: boolean; offRule?: boolean };
  status: 'visible' | 'hidden';
  hiddenAt?: Date;
  /** The author took the photo out of the final: no collage, no video, no popular-photo nomination. */
  hideFromFinal?: boolean;
  /** Who opened the photo full screen, and when they first did; a replacement starts afresh. */
  viewers?: Record<string, Date>;
  /** The author's short line under the photo; a replacement keeps it unless a new one comes with it. */
  caption?: string;
}

/** One person's like under one photo; likes are the votes of the game (design 6a, 9). */
export interface Like {
  groupId: string;
  dayIndex: number;
  /** Author of the photo. */
  authorMemberId: string;
  likerMemberId: string;
  createdAt: Date;
}

/** A comment under a photo; `memberId` wrote it, `authorMemberId` took the photo. */
export interface Comment {
  id: string;
  groupId: string;
  dayIndex: number;
  authorMemberId: string;
  memberId: string;
  text: string;
  createdAt: Date;
  /** Set when the writer changed the text after posting. */
  editedAt?: Date;
}

export type ComplaintReason = 'inappropriate' | 'not_task' | 'other';

export interface Complaint {
  /** `${dd}_${authorMemberId}_${complainerMemberId}`: one complaint per complainer and photo. */
  id: string;
  groupId: string;
  dayIndex: number;
  authorMemberId: string;
  complainerMemberId: string;
  reason: ComplaintReason;
  status: 'open' | 'resolved';
  createdAt: Date;
  resolvedAt?: Date;
}

/**
 * A report about a comment or a member, kept apart from photo complaints so their rules stay as they were.
 * `target: 'member'` comes from a block: the organizer learns of it, the blocked member does not.
 */
export interface Report {
  /** `c_${commentId}_${reporter}` or `m_${targetMemberId}_${reporter}`: one per reporter and target. */
  id: string;
  groupId: string;
  target: 'comment' | 'member';
  /** The comment's writer, or the blocked member. */
  targetMemberId: string;
  reporterMemberId: string;
  commentId?: string;
  /** Where the comment sits: the photo of `photoAuthorId` on `dayIndex`. */
  dayIndex?: number;
  photoAuthorId?: string;
  reason: ComplaintReason;
  status: 'open' | 'resolved';
  createdAt: Date;
  resolvedAt?: Date;
}

export type NotificationKind =
  | 'day_opened'
  | 'photos_revealed'
  | 'my_turn'
  | 'reminder'
  | 'comment'
  | 'likes'
  | 'pending_member'
  | 'complaint'
  | 'retention_warning'
  | 'santa_drawn'
  | 'santa_hint'
  | 'santa_too_few'
  | 'santa_cancelled'
  | 'nudge'
  | 'new_game';

/** One entry of a member's bell list; `memberId` is the addressee (`org:<uid>` for a non-playing organizer). */
export interface Notification {
  /** `${memberId}_${key}`; the key makes an event idempotent. */
  id: string;
  groupId: string;
  memberId: string;
  kind: NotificationKind;
  dayIndex?: number;
  actorMemberId?: string;
  /** Number of likes for `likes`; days left before the group is erased for `retention_warning`. */
  count?: number;
  createdAt: Date;
  readAt?: Date;
  /** Set when a push was sent for it; the daily cap counts these. */
  pushedAt?: Date;
}

/** The organizer's Secret Santa: when names are drawn, a gift budget and the exchange day. */
export interface SantaSettings {
  drawAt: Date;
  /** Free text such as "до 500 грн". */
  budget?: string;
  /** Local date (YYYY-MM-DD) of the exchange; who gave to whom is revealed from then on. */
  exchangeDate?: string;
  /** Set once the names were drawn; never drawn twice. */
  drawnAt?: Date;
  /** Set when the draw date came with fewer than three participants. */
  tooFewAt?: Date;
}

/** One participant of a group's Secret Santa; `receiverMemberId` is seen only by this giver. */
export interface SantaEntry {
  groupId: string;
  memberId: string;
  wishlist: string;
  joinedAt: Date;
  receiverMemberId?: string;
  /** Anonymous hints this giver sent to their receiver. */
  hints: { text: string; at: Date }[];
}

/** A one-time link the organizer made for one named person; only the code's hash is kept. */
export interface PersonalInvite {
  codeHash: string;
  name: string;
  createdAt: Date;
  /** The member who joined with it; set once. */
  usedBy?: string;
}

/** Prize names for places 1 to 3 and the nominations; the game only shows them. */
export interface Prizes {
  places: string[];
  fastest?: string;
  popular?: string;
  sympathy?: string;
  /** Members see the prizes during the game; otherwise only in the final. */
  showNow: boolean;
}
