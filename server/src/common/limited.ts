/**
 * Maps [items] through [work] with at most [limit] calls in flight; results keep the input order.
 *
 * Each store call costs a network round trip, so walking hundreds of groups one by one does not fit
 * in the minute between ticks, while firing all of them at once floods the database.
 */
export async function mapLimited<T, R>(
  items: readonly T[],
  limit: number,
  work: (item: T, index: number) => Promise<R>,
): Promise<R[]> {
  const results = new Array<R>(items.length);
  let next = 0;
  const lane = async (): Promise<void> => {
    while (next < items.length) {
      const index = next++;
      results[index] = await work(items[index], index);
    }
  };
  await Promise.all(Array.from({ length: Math.min(limit, items.length) }, lane));
  return results;
}

/** Groups are independent; this many at once keeps a launch-size tick well inside its minute. */
export const groupsInFlight = 25;

/** Members of one group handled at once, so one big group cannot hold its lane for long. */
export const membersInFlight = 10;
