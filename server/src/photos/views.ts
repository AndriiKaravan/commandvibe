import { UploadSource } from '../data/models';

export interface SubmissionModeration {
  takenBefore: boolean;
  /** The group takes camera photos only and this one breaks the rule. */
  offRule: boolean;
  takenAt?: string;
  source: UploadSource;
  openComplaints: number;
}

export interface LikeInfo {
  count: number;
  /** Whether the viewer likes the photo. */
  mine: boolean;
  /** Whether the viewer may like it: a player, another person's visible photo, seen in full. */
  canLike: boolean;
  /** Who liked it; absent when the group shows only the count. */
  by?: { memberId: string; displayName: string; avatar?: string }[];
}

export interface SubmissionView {
  memberId: string;
  displayName: string;
  avatar?: string;
  submittedAt: string;
  access: 'full' | 'blur';
  likes: LikeInfo;
  /** Comments under the photo; zero for a photo the viewer sees blurred. */
  commentCount: number;
  /** The author's line under the photo; only with the photo in full, or for the author. */
  caption?: string;
  /** Only for `full`; a short-lived link to the server. */
  photoUrl?: string;
  blurUrl: string;
  width: number;
  height: number;
  mine: boolean;
  /** Author only: how many of the other players opened the photo, and who when the group shows names. */
  views?: { count: number; total: number; names?: string[] };
  /** Author only: the photo stays out of the final. */
  hideFromFinal?: boolean;
  /** Author only: needed to replace the photo. */
  version?: string;
  /** Author and owner. */
  status?: 'visible' | 'hidden';
  /** Owner only. */
  moderation?: SubmissionModeration;
}

/** One photo of the feed before paging: the day-list view plus where it belongs. */
export interface FeedEntry {
  view: SubmissionView;
  dayIndex: number;
  taskTitle: { uk: string; en?: string };
  /** When this day's photos become visible to everyone. */
  revealAt: string;
}

export interface DaySubmissionsView {
  dayIndex: number;
  revealAt: string;
  revealed: boolean;
  canSubmit: boolean;
  /** The apps offer only the camera. */
  cameraOnly: boolean;
  mine?: SubmissionView;
  /** Everyone else's visible photos, oldest first. */
  items: SubmissionView[];
  /** Visible submissions of the day, whoever is looking. */
  total: number;
  serverTime: string;
}

/** A photo on the meeting room's TV: no member id, blurred until the day's reveal. */
export interface RoomPhoto {
  displayName: string;
  avatar?: string;
  access: 'full' | 'blur';
  photoUrl?: string;
  blurUrl: string;
  width: number;
  height: number;
}
