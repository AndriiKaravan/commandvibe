/** Draws Secret Santa names whose date came; called from the Scheduler tick. */
export interface SantaRunner {
  run(now: Date): Promise<number>;
}

export const SANTA_RUNNER = Symbol('SantaRunner');
