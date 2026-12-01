import { allPackTasks, packTasks } from '../content/task-packs.data';
import { catalog } from '../content/task-catalog';
import { isOfferedInMonth } from '../content/task-catalog.model';
import { TaskRef } from '../data/models';
import { autoPick, nextOther } from './task-picker';

/** Small seeded generator so a failing shuffle can be reproduced. */
function seeded(seed: number): () => number {
  let state = seed;
  return () => {
    state = (state * 1664525 + 1013904223) % 4294967296;
    return state / 4294967296;
  };
}

const byId = new Map(catalog.map((task) => [task.id, task]));
const taskOf = (ref: TaskRef) => {
  if (ref.kind !== 'catalog') {
    throw new Error('expected a catalog task');
  }
  return byId.get(ref.taskId)!;
};

describe('autoPick', () => {
  it('should pick one distinct catalog task per day', () => {
    const picks = autoPick({ startDate: '2026-12-01', days: 31, categories: ['home'] }, seeded(1));
    const ids = picks.map((ref) => taskOf(ref).id);
    expect(picks).toHaveLength(31);
    expect(new Set(ids).size).toBe(31);
  });

  it('should take only winter tasks for 31 winter days in December', () => {
    const picks = autoPick({ startDate: '2026-12-01', days: 31, categories: ['winter'] }, seeded(2));
    expect(picks.every((ref) => taskOf(ref).categories.includes('winter'))).toBe(true);
  });

  it('should never offer a summer task in December even when the category is narrow', () => {
    const picks = autoPick({ startDate: '2026-12-01', days: 31, categories: ['pair'] }, seeded(3));
    const tasks = picks.map(taskOf);
    expect(new Set(tasks.map((task) => task.id)).size).toBe(31);
    expect(tasks.some((task) => task.categories.includes('summer'))).toBe(false);
    // Pair tasks come first; the rest is filled from any seasonal task.
    expect(tasks.filter((task) => task.categories.includes('pair')).length).toBeGreaterThanOrEqual(30);
  });

  it('should respect the season of each day when a game crosses into May', () => {
    const picks = autoPick({ startDate: '2027-04-28', days: 7, categories: ['summer'] }, seeded(4));
    const dates = ['2027-04-28', '2027-04-29', '2027-04-30', '2027-05-01', '2027-05-02', '2027-05-03', '2027-05-04'];
    picks.forEach((ref, day) => {
      expect(isOfferedInMonth(taskOf(ref), Number(dates[day].slice(5, 7)))).toBe(true);
    });
    expect(picks.slice(0, 3).some((ref) => taskOf(ref).categories.includes('summer'))).toBe(false);
    expect(picks.slice(3).every((ref) => taskOf(ref).categories.includes('summer'))).toBe(true);
  });

  it('should differ between random sources', () => {
    const a = autoPick({ startDate: '2026-12-01', days: 7, categories: ['home'] }, seeded(5));
    const b = autoPick({ startDate: '2026-12-01', days: 7, categories: ['home'] }, seeded(6));
    expect(a).not.toEqual(b);
  });
});

describe('nextOther', () => {
  it('should return a task from the same categories that is not used yet', () => {
    const used = new Set(['desk-view', 'mug-story']);
    const ref = nextOther({ date: '2026-12-05', categories: ['office'], used }, seeded(7))!;
    const task = taskOf(ref);
    expect(used.has(task.id)).toBe(false);
    expect(task.categories).toContain('office');
  });

  it('should fall back to any seasonal task when the categories are exhausted', () => {
    const used = new Set(catalog.filter((task) => task.categories.includes('winter')).map((task) => task.id));
    const ref = nextOther({ date: '2026-12-05', categories: ['winter'], used }, seeded(8))!;
    const task = taskOf(ref);
    expect(used.has(task.id)).toBe(false);
    expect(isOfferedInMonth(task, 12)).toBe(true);
  });

  it('should return undefined when nothing is left', () => {
    const used = new Set(catalog.map((task) => task.id));
    expect(nextOther({ date: '2026-12-05', categories: ['home'], used }, seeded(9))).toBeUndefined();
  });
});

describe('packs', () => {
  const seq = (() => {
    let state = 5;
    return () => {
      state = (state * 1664525 + 1013904223) % 4294967296;
      return state / 4294967296;
    };
  })();

  it('should fill the days with the pack first and the base catalog after it', () => {
    const spring = new Set(packTasks.spring.map((task) => task.id));
    const picks = autoPick({ startDate: '2027-04-01', days: 20, categories: ['street'], pack: 'spring' }, seq);
    const ids = picks.map((pick) => (pick.kind === 'catalog' ? pick.taskId : ''));
    expect(ids).toHaveLength(20);
    expect(ids.slice(0, packTasks.spring.length).every((id) => spring.has(id))).toBe(true);
    expect(ids.slice(packTasks.spring.length).some((id) => spring.has(id))).toBe(false);
    expect(new Set(ids).size).toBe(20);
  });

  it('should give "Other" a pack task the game does not use yet', () => {
    const used = new Set(packTasks.teambuilding.slice(1).map((task) => task.id));
    const other = nextOther({ date: '2027-02-01', categories: ['office'], used, pack: 'teambuilding' }, seq);
    expect(other).toEqual({ kind: 'catalog', taskId: packTasks.teambuilding[0].id });
  });

  it('should draw on the base catalog alone when no pack is chosen', () => {
    const picks = autoPick({ startDate: '2026-12-01', days: 7, categories: ['home'] }, seq);
    const packIds = new Set(allPackTasks.map((task) => task.id));
    expect(picks.some((pick) => pick.kind === 'catalog' && packIds.has(pick.taskId))).toBe(false);
  });

  it.each(['newyear', 'winter', 'birthday'] as const)('should fill the first days from the %s pack', (pack) => {
    const own = new Set(packTasks[pack].map((task) => task.id));
    const picks = autoPick({ startDate: '2026-12-01', days: 10, categories: ['home'], pack }, seq);
    expect(picks.every((pick) => pick.kind === 'catalog' && own.has(pick.taskId))).toBe(true);
    expect(new Set(picks.map((pick) => (pick.kind === 'catalog' ? pick.taskId : ''))).size).toBe(10);
  });
});
