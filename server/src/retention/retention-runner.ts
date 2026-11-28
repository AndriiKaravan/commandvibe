/** Runs the due deletions and warnings; called from the Scheduler tick. */
export interface RetentionRunner {
  run(now: Date): Promise<number>;
}

export const RETENTION_RUNNER = Symbol('RetentionRunner');
