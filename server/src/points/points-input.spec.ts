import { aCell, aMember } from '../data/repositories.contract';
import { pointsInputOf } from './points-input';

describe('pointsInputOf', () => {
  it('should carry the double window of surprise days and the jokers of active players only', () => {
    const doubleUntil = new Date(Date.UTC(2026, 11, 1, 12));
    const active = {
      ...aMember('g', 'Ira'),
      jokers: { used: [{ dayIndex: 0, kind: 'double' as const }], given: 0, received: 0 },
    };
    const removed = {
      ...aMember('g', 'Taras'),
      status: 'removed' as const,
      jokers: { used: [{ dayIndex: 0, kind: 'skip' as const }], given: 0, received: 0 },
    };
    const input = pointsInputOf([active, removed], [aCell('g', 0, { doubleUntil }), aCell('g', 1)], [], []);
    expect([...input.doubleUntil!]).toEqual([[0, doubleUntil]]);
    expect(input.doubles).toEqual([{ memberId: active.id, dayIndex: 0 }]);
    expect(input.skips).toEqual([]);
  });
});
