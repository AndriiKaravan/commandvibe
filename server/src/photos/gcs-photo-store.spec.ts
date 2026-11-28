import type { Bucket } from '@google-cloud/storage';
import { GcsPhotoStore, deleteConcurrency } from './gcs-photo-store';

/** A bucket whose deletes take a tick, so overlapping calls can be counted. */
function slowBucket(count: number) {
  let running = 0;
  let peak = 0;
  const deleted: string[] = [];
  const file = (name: string) => ({
    name,
    delete: async () => {
      running++;
      peak = Math.max(peak, running);
      await new Promise((resolve) => setTimeout(resolve, 1));
      deleted.push(name);
      running--;
    },
  });
  const files = Array.from({ length: count }, (_, i) => file(`groups/g1/${i}.webp`));
  const bucket = { getFiles: async () => [files], file } as unknown as Bucket;
  return { bucket, deleted, peak: () => peak };
}

describe('GcsPhotoStore', () => {
  it('should delete every file of a prefix without starting them all at once', async () => {
    const { bucket, deleted, peak } = slowBucket(deleteConcurrency * 3 + 5);

    const removed = await new GcsPhotoStore(bucket).deletePrefix('groups/g1/');

    expect(removed).toBe(deleteConcurrency * 3 + 5);
    expect(deleted).toHaveLength(deleteConcurrency * 3 + 5);
    expect(peak()).toBeLessThanOrEqual(deleteConcurrency);
  });
});
