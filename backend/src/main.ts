import 'reflect-metadata';
import { NestFactory } from '@nestjs/core';
import type { NestExpressApplication } from '@nestjs/platform-express';
import { AppModule } from './app.module.js';
import { readConfig } from './config.js';
import { configure } from './configure.js';

// Vercel reconnaît NestJS à l'import ci-dessus : garder le démarrage ici.
const config = readConfig();
const app = await NestFactory.create<NestExpressApplication>(AppModule.with(config), {
  logger: ['error', 'warn', 'log'],
});
await configure(app, config).listen(config.port, '0.0.0.0');
