import { Cell } from '../data/models';
import { maxWheelNames, meetingWheel, pickPicker, spinDoors, drawPairs } from './roulette';

function seeded(seed: number): () => number {
  let state = seed;
  return () => {
    state = (state * 1664525 + 1013904223) % 4294967296;
    return state / 4294967296;
  };
}

const cellPickedBy = (day: number, pickerMemberId?: string): Cell => ({
  groupId: 'g',
  dayIndex: day,
  task: { kind: 'catalog', taskId: 'x' },
  opensAt: new Date(0),
  state: 'open',
  pickerMemberId,
});

describe('pickPicker', () => {
  it('should choose among the members who spun the least', () => {
    const cells = [cellPickedBy(0, 'a'), cellPickedBy(1, 'a'), cellPickedBy(2, 'b')];
    for (let seed = 1; seed <= 20; seed++) {
      expect(pickPicker(['a', 'b', 'c'], cells, seeded(seed))).toBe('c');
    }
  });

  it('should give everyone a turn before anyone gets a second one', () => {
    const cells: Cell[] = [];
    const turns: string[] = [];
    const random = seeded(11);
    for (let day = 0; day < 6; day++) {
      const picker = pickPicker(['a', 'b', 'c'], cells, random)!;
      turns.push(picker);
      cells.push(cellPickedBy(day, picker));
    }
    expect(new Set(turns.slice(0, 3)).size).toBe(3);
    expect(new Set(turns.slice(3, 6)).size).toBe(3);
  });

  it('should return undefined without candidates', () => {
    expect(pickPicker([], [], seeded(1))).toBeUndefined();
  });

  it('should ignore cells whose picker is not a candidate', () => {
    expect(pickPicker(['a'], [cellPickedBy(0, 'gone')], seeded(1))).toBe('a');
  });
});

describe('spinDoors', () => {
  it('should be a permutation of the closed days with a winner inside', () => {
    const { doors, winnerIndex } = spinDoors([3, 4, 5, 9], seeded(3));
    expect([...doors].sort((a, b) => a - b)).toEqual([3, 4, 5, 9]);
    expect(winnerIndex).toBeGreaterThanOrEqual(0);
    expect(winnerIndex).toBeLessThan(doors.length);
  });

  it('should be able to land on every door', () => {
    const winners = new Set<number>();
    const random = seeded(4);
    for (let i = 0; i < 200; i++) {
      const { doors, winnerIndex } = spinDoors([1, 2, 3], random);
      winners.add(doors[winnerIndex]);
    }
    expect(winners).toEqual(new Set([1, 2, 3]));
  });
});

describe('meetingWheel', () => {
  it('should always carry the winner and at most twelve names, each once', () => {
    const ids = Array.from({ length: 30 }, (_, i) => `m${i}`);
    const wheel = meetingWheel(ids, 'm17', Math.random);
    expect(wheel).toContain('m17');
    expect(wheel).toHaveLength(maxWheelNames);
    expect(new Set(wheel).size).toBe(wheel.length);
  });

  it('should show everyone in a small group', () => {
    expect(meetingWheel(['a', 'b', 'c'], 'b', Math.random).sort()).toEqual(['a', 'b', 'c']);
  });
});

describe('drawPairs', () => {
  const random = (() => {
    let state = 7;
    return () => {
      state = (state * 1664525 + 1013904223) % 4294967296;
      return state / 4294967296;
    };
  })();

  it('should put everyone in exactly one pair, with one trio for an odd count', () => {
    const groups = drawPairs(['a', 'b', 'c', 'd', 'e'], [], random);
    expect(groups.map((group) => group.length).sort()).toEqual([2, 3]);
    expect(groups.flat().sort()).toEqual(['a', 'b', 'c', 'd', 'e']);
  });

  it('should pair people who have not been together before', () => {
    const history = [
      [
        ['a', 'b'],
        ['c', 'd'],
      ],
    ];
    for (let run = 0; run < 20; run++) {
      const groups = drawPairs(['a', 'b', 'c', 'd'], history, random);
      expect(groups.some((group) => group.includes('a') && group.includes('b'))).toBe(false);
      expect(groups.some((group) => group.includes('c') && group.includes('d'))).toBe(false);
    }
  });

  it('should leave a lone player without a pair and nobody with no one', () => {
    expect(drawPairs(['a'], [], random)).toEqual([]);
    expect(drawPairs([], [], random)).toEqual([]);
  });
});
