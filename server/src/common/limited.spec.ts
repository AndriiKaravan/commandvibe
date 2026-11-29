import { mapLimited } from './limited';

describe('mapLimited', () => {
  it('should run at most [limit] jobs at once and return results in input order', async () => {
    let running = 0;
    let peak = 0;
    const results = await mapLimited([5, 1, 4, 2, 3, 0, 6], 3, async (delay) => {
      running++;
      peak = Math.max(peak, running);
      await new Promise((resolve) => setTimeout(resolve, delay));
      running--;
      return delay * 10;
    });

    expect(peak).toBe(3);
    expect(results).toEqual([50, 10, 40, 20, 30, 0, 60]);
  });

  it('should start the next job as soon as one finishes, not wait for a whole batch', async () => {
    jest.useFakeTimers();
    try {
      const started: number[] = [];
      const done = mapLimited([60, 5, 5, 5], 2, async (delay, index) => {
        started.push(index);
        await new Promise((resolve) => setTimeout(resolve, delay));
      });
      await jest.advanceTimersByTimeAsync(10);
      // The 60 ms job still holds one lane, yet the short ones keep flowing through the other.
      expect(started).toEqual([0, 1, 2, 3]);
      await jest.advanceTimersByTimeAsync(60);
      await done;
    } finally {
      jest.useRealTimers();
    }
  });

  it('should reject with the first failure', async () => {
    await expect(
      mapLimited([1, 2, 3], 2, async (value) => {
        if (value === 2) {
          throw new Error('boom');
        }
        return value;
      }),
    ).rejects.toThrow('boom');
  });

  it('should return an empty list for no items', async () => {
    expect(await mapLimited([], 4, async () => 1)).toEqual([]);
  });
});
