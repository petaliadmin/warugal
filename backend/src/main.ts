import 'reflect-metadata';
import { readConfig } from './config.js';
import { createApp } from './create-app.js';

const config = readConfig();
const app = await createApp(config);
await app.listen(config.port, '0.0.0.0');
