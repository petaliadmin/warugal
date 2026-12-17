import { ValidationPipe } from '@nestjs/common';
import { NestFactory } from '@nestjs/core';
import type { NestExpressApplication } from '@nestjs/platform-express';
import { DocumentBuilder, SwaggerModule } from '@nestjs/swagger';
import helmet from 'helmet';
import { AppModule } from './app.module.js';
import type { Config } from './config.js';

/** Monte l'application ; partagé entre le serveur et les tests. */
export async function createApp(config: Config, quiet = false): Promise<NestExpressApplication> {
  const app = await NestFactory.create<NestExpressApplication>(AppModule.with(config), {
    logger: quiet ? false : ['error', 'warn', 'log'],
  });
  app.set('trust proxy', config.trustProxy);
  app.use(helmet());
  app.useBodyParser('json', { limit: '32kb' });
  app.setGlobalPrefix('v1');
  app.useGlobalPipes(
    new ValidationPipe({ whitelist: true, forbidNonWhitelisted: true, transform: true }),
  );
  if (config.corsOrigins.length > 0) app.enableCors({ origin: config.corsOrigins });
  app.enableShutdownHooks();
  if (!config.production) {
    const document = SwaggerModule.createDocument(
      app,
      new DocumentBuilder().setTitle('API Warugal').setVersion('1').addBearerAuth().build(),
    );
    SwaggerModule.setup('docs', app, document);
  }
  return app;
}
