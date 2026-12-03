import 'reflect-metadata';
import { INestApplication } from '@nestjs/common';
import { NestFactory } from '@nestjs/core';
import { AppModule } from './app.module';
import { JsonLogger, requestLogger } from './common/observability';
import { allowedOrigins } from './common/origins';

export function configureApp(app: INestApplication): void {
  app.enableCors({
    origin: allowedOrigins(),
    allowedHeaders: [
      'authorization',
      'content-type',
      'x-realtime-session',
      'x-firebase-appcheck',
      'x-app-platform',
      'x-app-build',
      'x-photo-caption',
      'content-length',
    ],
    exposedHeaders: ['retry-after'],
  });
  app.enableShutdownHooks();
}

async function bootstrap(): Promise<void> {
  const storage = process.env.STORAGE === 'memory' ? 'memory' : 'firestore';
  // The seed route never exists outside NODE_ENV=test with memory storage.
  const testSeed = process.env.NODE_ENV === 'test' && storage === 'memory';
  // On Cloud Run every line is JSON for Cloud Logging; local runs keep Nest's readable output.
  const logger = process.env.K_SERVICE ? new JsonLogger() : undefined;
  const app = await NestFactory.create(AppModule.forRoot({ storage, testSeed }), logger ? { logger } : {});
  if (logger) {
    app.use(requestLogger(logger));
  }
  configureApp(app);
  await app.listen(Number(process.env.PORT ?? 3000), '0.0.0.0');
}

if (require.main === module) {
  void bootstrap();
}
