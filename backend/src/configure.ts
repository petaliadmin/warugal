import { ValidationPipe } from '@nestjs/common';
import type { NestExpressApplication } from '@nestjs/platform-express';
import { DocumentBuilder, SwaggerModule } from '@nestjs/swagger';
import { hidePoweredBy, hsts, noSniff, referrerPolicy } from 'helmet';
import type { Config } from './config.js';

/** Réglages communs au serveur et aux tests. */
export function configure(app: NestExpressApplication, config: Config): NestExpressApplication {
  app.set('trust proxy', config.trustProxy);
  app.use(hidePoweredBy(), hsts(), noSniff(), referrerPolicy());
  app.useBodyParser('json', { limit: '32kb' });
  // Formulaires de la page de modération.
  app.useBodyParser('urlencoded', { limit: '8kb', extended: false });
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
