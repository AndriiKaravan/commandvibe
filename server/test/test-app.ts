import { URL_SEALER } from '../src/chat-webhooks/webhook-announcer';
import { INestApplication, UnauthorizedException } from '@nestjs/common';
import { Test } from '@nestjs/testing';
import { AppModule } from '../src/app.module';
import { CLOCK } from '../src/auth/session.service';
import { APP_CHECK_MODE, AppCheckMode } from '../src/shared/app_check';
import { FirebaseService, VerifiedFirebaseUser } from '../src/firebase/firebase.service';
import { OidcVerifier, TICK_CONFIG, TickConfig, OIDC_VERIFIER } from '../src/game/tick.guard';
import { configureApp } from '../src/main';
import { RATE_LIMITS_ON } from '../src/common/rate-limit';
import sharp from 'sharp';

// Each e2e worker boots its own app; libvips taking every core in each of them starves the rest.
sharp.concurrency(2);

/** Firebase Auth stand-in: an id token is a key of [users]. */
export class FakeFirebase implements Pick<FirebaseService, 'verifyIdToken' | 'deleteUser'> {
  readonly users = new Map<string, VerifiedFirebaseUser>();
  readonly deleted: string[] = [];

  async deleteUser(uid: string): Promise<void> {
    this.deleted.push(uid);
    this.users.delete(uid);
  }

  async verifyIdToken(idToken: string): Promise<VerifiedFirebaseUser> {
    const user = this.users.get(idToken);
    if (!user) {
      throw new UnauthorizedException();
    }
    return user;
  }
}

/** Boots the real application module on a random port for e2e tests. */
export async function createTestApp(
  options: {
    firebase?: FakeFirebase;
    appCheckMode?: AppCheckMode;
    testSeed?: boolean;
    tick?: { config: TickConfig; verifier: OidcVerifier };
    /** Replaces the server clock; tests move time by assigning `clock.now`. */
    clock?: { now: Date };
    /** Fixtures join dozens of players from one address, so limits are off unless a test asks. */
    rateLimits?: boolean;
    /** As on a server without WEBHOOK_URL_KEY: Slack and Teams news is off. */
    webhooksOff?: boolean;
  } = {},
): Promise<INestApplication> {
  const builder = Test.createTestingModule({
    imports: [AppModule.forRoot({ storage: 'memory', testSeed: options.testSeed })],
  })
    .overrideProvider(FirebaseService)
    .useValue(options.firebase ?? new FakeFirebase())
    .overrideProvider(APP_CHECK_MODE)
    .useValue(options.appCheckMode ?? 'off')
    .overrideProvider(RATE_LIMITS_ON)
    .useValue(options.rateLimits === true);
  if (options.webhooksOff) {
    builder.overrideProvider(URL_SEALER).useValue(null);
  }
  const clock = options.clock;
  if (clock) {
    builder.overrideProvider(CLOCK).useValue(() => new Date(clock.now));
  }
  if (options.tick) {
    builder
      .overrideProvider(TICK_CONFIG)
      .useValue(options.tick.config)
      .overrideProvider(OIDC_VERIFIER)
      .useValue(options.tick.verifier);
  }
  const moduleRef = await builder.compile();
  const app = moduleRef.createNestApplication();
  configureApp(app);
  await app.listen(0, '127.0.0.1');
  return app;
}
