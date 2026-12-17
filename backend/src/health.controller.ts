import { Controller, Get } from '@nestjs/common';
import { ApiTags } from '@nestjs/swagger';
import { SkipThrottle } from '@nestjs/throttler';
import { Public } from './auth/auth.guard.js';
import { Database } from './db/database.js';

@Public()
@SkipThrottle()
@ApiTags('État')
@Controller('health')
export class HealthController {
  constructor(private readonly db: Database) {}

  /** Répond seulement si la base répond aussi. */
  @Get()
  async check() {
    await this.db.one('select 1');
    return { status: 'ok' };
  }
}
