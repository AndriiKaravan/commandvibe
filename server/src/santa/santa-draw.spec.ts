import { SantaEntry } from '../data/models';
import { drawCycle, withoutMember } from './santa-draw';

/** Deterministic pseudo-random numbers, so a failing case can be replayed. */
const seeded = (seed: number) => () => {
  seed = (seed * 1103515245 + 12345) % 2 ** 31;
  return seed / 2 ** 31;
};

const entry = (memberId: string, receiverMemberId?: string): SantaEntry => ({
  groupId: 'g',
  memberId,
  wishlist: '',
  joinedAt: new Date(0),
  hints: [],
  receiverMemberId,
});

describe('drawCycle', () => {
  it('should give everyone exactly one receiver who is not themselves, in one ring', () => {
    for (let n = 3; n <= 12; n++) {
      for (let seed = 1; seed <= 20; seed++) {
        const ids = Array.from({ length: n }, (_, i) => `m${i}`);
        const pairs = drawCycle(ids, seeded(seed));

        expect([...pairs.keys()].sort()).toEqual([...ids].sort());
        expect(new Set(pairs.values()).size).toBe(n);
        for (const [giver, receiver] of pairs) {
          expect(receiver).not.toBe(giver);
        }
        const seen = new Set<string>();
        let current = ids[0];
        while (!seen.has(current)) {
          seen.add(current);
          current = pairs.get(current)!;
        }
        expect(seen.size).toBe(n);
      }
    }
  });

  it('should never pair two people with each other from three up', () => {
    const pairs = drawCycle(['a', 'b', 'c'], seeded(7));
    for (const [giver, receiver] of pairs) {
      expect(pairs.get(receiver)).not.toBe(giver);
    }
  });

  it('should refuse fewer than three people', () => {
    expect(() => drawCycle(['a', 'b'], Math.random)).toThrow('santa_too_few');
  });
});

describe('withoutMember', () => {
  it('should hand the leaver’s receiver to the one who gave to them', () => {
    const ring = [entry('a', 'b'), entry('b', 'c'), entry('c', 'd'), entry('d', 'a')];

    expect(withoutMember(ring, 'c')).toEqual([{ giver: 'b', receiver: 'd' }]);
  });

  it('should leave the last giver without a receiver rather than with themselves', () => {
    const ring = [entry('a', 'b'), entry('b', 'a')];

    expect(withoutMember(ring, 'b')).toEqual([{ giver: 'a', receiver: undefined }]);
  });

  it('should change nothing before the draw', () => {
    expect(withoutMember([entry('a'), entry('b')], 'a')).toEqual([]);
  });
});
