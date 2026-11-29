import { Controller, Inject, Logger, Optional, Post, UseGuards } from '@nestjs/common';
import { CLOCK } from '../auth/session.service';
import { groupsInFlight, mapLimited } from '../common/limited';
import { groupTag, logEvent } from '../common/observability';
import { Public } from '../common/public.decorator';
import { GROUPS, GroupRepository } from '../data/repositories';
import { CHAT_QUEUE_RUNNER, ChatQueueRunner } from '../notifications/chat-announcer';
import { REMINDER_RUNNER, ReminderRunner } from '../notifications/notification-sink';
import { RETENTION_RUNNER, RetentionRunner } from '../retention/retention-runner';
import { SANTA_RUNNER, SantaRunner } from '../santa/santa-runner';
import { GameEngine } from './game-engine';
import { TickGuard } from './tick.guard';

/** Called every minute by Cloud Scheduler so days open on time even when nobody has the app open. */
@Controller('internal')
export class TickController {
  private readonly logger = new Logger(TickController.name);

  constructor(
    private readonly engine: GameEngine,
    @Inject(GROUPS) private readonly groups: GroupRepository,
    @Inject(CLOCK) private readonly now: () => Date,
    @Optional() @Inject(REMINDER_RUNNER) private readonly reminders?: ReminderRunner,
    @Optional() @Inject(RETENTION_RUNNER) private readonly retention?: RetentionRunner,
    @Optional() @Inject(CHAT_QUEUE_RUNNER) private readonly chatQueue?: ChatQueueRunner,
    @Optional() @Inject(SANTA_RUNNER) private readonly santa?: SantaRunner,
  ) {}

  // Public for the session and App Check guards: the tick authenticates with its own OIDC guard.
  @Public()
  @UseGuards(TickGuard)
  @Post('tick')
  async tick(): Promise<{ advanced: number; failed: number }> {
    const now = this.now();
    const started = Date.now();
    const groups = await this.groups.listWithGame(['draft', 'active']);
    let failed = 0;
    await mapLimited(groups, groupsInFlight, async (group) => {
      // One broken group must not stop the others from opening their days on time.
      try {
        await this.engine.advance(group.id, now);
      } catch (error) {
        failed++;
        this.logger.error(
          `advance failed for group ${groupTag(group.id)}`,
          error instanceof Error ? error.stack : String(error),
        );
      }
    });
    // Reminders are a nicety: a failure must not turn the tick into an error.
    await this.reminders?.run(now).catch((error: unknown) => {
      this.logger.warn(`reminders failed: ${error instanceof Error ? error.name : 'unknown'}`);
      logEvent('ERROR', 'tick_step_failed', { step: 'reminders' });
    });
    await this.retention?.run(now).catch((error: unknown) => {
      this.logger.warn(`retention failed: ${error instanceof Error ? error.name : 'unknown'}`);
      logEvent('ERROR', 'tick_step_failed', { step: 'retention' });
    });
    await this.chatQueue?.flush(now).catch((error: unknown) => {
      this.logger.warn(`held chat messages failed: ${error instanceof Error ? error.name : 'unknown'}`);
      logEvent('ERROR', 'tick_step_failed', { step: 'chat_queue' });
    });
    await this.santa?.run(now).catch((error: unknown) => {
      this.logger.warn(`santa draws failed: ${error instanceof Error ? error.name : 'unknown'}`);
      logEvent('ERROR', 'tick_step_failed', { step: 'santa' });
    });
    logEvent(failed > 0 ? 'WARNING' : 'INFO', 'tick', {
      durationMs: Date.now() - started,
      groups: groups.length,
      failed,
    });
    return { advanced: groups.length - failed, failed };
  }
}
