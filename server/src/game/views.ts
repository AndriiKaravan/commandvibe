import { catalog, retiredCatalog } from '../content/task-catalog';
import { allPackTasks } from '../content/task-packs.data';
import { Category, TaskCatalogEntry, categories } from '../content/task-catalog.model';
import { Cell, CellState, GameSettings, RouletteSpin, TaskRef } from '../data/models';
import { addDays, revealAt } from './game-time';

/** A task as clients see it; a catalog task keeps its id, a custom one has none. */
export interface TaskView {
  id?: string;
  title: { uk: string; en?: string };
  description: { uk: string; en?: string };
  categories?: Category[];
  custom: boolean;
}

export interface DayView {
  dayIndex: number;
  date: string;
  opensAt: string;
  state: CellState;
  /** When this open day's photos become visible to everyone. */
  revealAt?: string;
  /** Absent for a member until the day is open: players must not see tasks ahead. */
  task?: TaskView;
}

export interface CalendarView {
  game?: GameSettings;
  days: DayView[];
  /** Lets clients correct their clock before animating anything. */
  serverTime: string;
}

export interface SpinView {
  startAt: string;
  durationMs: number;
  /** Day numbers around the wheel; never task titles. */
  doors: number[];
  winnerIndex: number;
  by: RouletteSpin['by'];
}

/** The meeting's people wheel as players see it: names around the wheel, the winner's place. */
export interface MemberSpinView {
  startAt: string;
  durationMs: number;
  candidates: { memberId: string; displayName: string; avatar?: string }[];
  winnerIndex: number;
}

export type TodayStatus = 'not_configured' | 'before_start' | 'active' | 'finished';

export interface TodayView {
  status: TodayStatus;
  game?: GameSettings;
  day?: DayView & {
    pickerMemberId?: string;
    pickDeadlineAt?: string;
    isMyTurn?: boolean;
    spin?: SpinView;
    memberSpin?: MemberSpinView;
    /** Big screen: someone has to spin, without saying who. */
    pickerChosen?: boolean;
    /** Organizer, meeting mode: the people wheel is waiting to be started. */
    canStartWheel?: boolean;
    vote?: VoteView;
    /** Organizer, vote mode: the vote can be ended now. */
    canCloseVote?: boolean;
    /** Pairs mode: the viewer's partners for today. */
    myPair?: { memberId: string; displayName: string; avatar?: string }[];
    /** Surprise mode: waiting for the hidden moment, or the end of the double points. */
    surprise?: { waiting: true } | { doubleUntil: string };
  };
  serverTime: string;
}

/** Vote mode: closed cards show only their categories; counts come once the vote is over. */
export interface VoteView {
  options: { dayIndex: number; categories: Category[]; custom: boolean }[];
  deadlineAt: string;
  total: number;
  myVote?: number;
  winnerIndex?: number;
  counts?: number[];
}

export interface CatalogTaskView extends TaskView {
  difficulty: TaskCatalogEntry['difficulty'];
  place: TaskCatalogEntry['place'];
}

/** Tasks that can be offered or picked today. */
export const catalogById: ReadonlyMap<string, TaskCatalogEntry> = new Map(
  [...catalog, ...allPackTasks].map((task) => [task.id, task]),
);

/** Everything that can be shown: calendars made before a task was retired still hold it. */
const displayById: ReadonlyMap<string, TaskCatalogEntry> = new Map(
  [...catalog, ...allPackTasks, ...retiredCatalog].map((task) => [task.id, task]),
);

export function taskView(ref: TaskRef): TaskView {
  if (ref.kind === 'custom') {
    return { title: ref.title, description: ref.description, custom: true };
  }
  const entry = displayById.get(ref.taskId);
  if (!entry) {
    return { id: ref.taskId, title: { uk: ref.taskId }, description: { uk: '' }, custom: false };
  }
  return {
    id: entry.id,
    title: entry.title,
    description: entry.description,
    categories: entry.categories,
    custom: false,
  };
}

export function dayView(cell: Cell, game: GameSettings, showTask: boolean, timeZone?: string): DayView {
  const view: DayView = {
    dayIndex: cell.dayIndex,
    date: addDays(game.startDate, cell.dayIndex),
    opensAt: cell.opensAt.toISOString(),
    state: cell.state,
  };
  if (timeZone && cell.state === 'open') {
    view.revealAt = revealAt(cell.opensAt, timeZone).toISOString();
  }
  if (showTask) {
    view.task = taskView(cell.task);
  }
  return view;
}

export function spinView(spin: RouletteSpin): SpinView {
  return {
    startAt: spin.startAt.toISOString(),
    durationMs: spin.durationMs,
    doors: spin.doors,
    winnerIndex: spin.winnerIndex,
    by: spin.by,
  };
}

/** Players learn a day's task once it is open and, after a roulette, once the wheel has stopped. */
export function taskVisibleToPlayers(cell: Cell, now: Date): boolean {
  if (cell.state !== 'open') {
    return false;
  }
  return !cell.spin || now.getTime() >= cell.spin.startAt.getTime() + cell.spin.durationMs;
}

export function calendarView(
  game: GameSettings | undefined,
  cells: Cell[],
  isOrganizer: boolean,
  now: Date,
  timeZone?: string,
): CalendarView {
  if (!game) {
    return { days: [], serverTime: now.toISOString() };
  }
  return {
    game,
    days: cells.map((cell) => dayView(cell, game, isOrganizer || taskVisibleToPlayers(cell, now), timeZone)),
    serverTime: now.toISOString(),
  };
}

/** Catalog search for the organizer's picker: optional category and a free-text query in either language. */
export function searchCatalog(category: Category | undefined, query: string | undefined): CatalogTaskView[] {
  const needle = query?.trim().toLocaleLowerCase('uk');
  return [...catalog, ...allPackTasks]
    .filter((task) => !category || task.categories.includes(category))
    .filter(
      (task) =>
        !needle ||
        [task.title.uk, task.title.en, task.description.uk, task.description.en].some((text) =>
          text.toLocaleLowerCase('uk').includes(needle),
        ),
    )
    .map((task) => ({
      ...taskView({ kind: 'catalog', taskId: task.id }),
      difficulty: task.difficulty,
      place: task.place,
    }));
}

export const isCategory = (value: unknown): value is Category => categories.includes(value as Category);

/** The card of a closed day: its categories (catalog) or a mark that the organizer wrote it. */
export function voteOption(cell: Cell): VoteView['options'][number] {
  const task = cell.task;
  return task.kind === 'catalog'
    ? { dayIndex: cell.dayIndex, categories: [...(displayById.get(task.taskId)?.categories ?? [])], custom: false }
    : { dayIndex: cell.dayIndex, categories: [], custom: true };
}
