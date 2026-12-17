import { Body, Controller, HttpCode, HttpStatus, Post } from '@nestjs/common';
import { ApiBearerAuth, ApiProperty, ApiTags } from '@nestjs/swagger';
import { Throttle } from '@nestjs/throttler';
import { IsIn, IsOptional, IsString, IsUUID, MaxLength } from 'class-validator';
import { UserId } from '../auth/auth.guard.js';
import { ApiError } from '../common/errors.js';
import { Database } from '../db/database.js';

const reasons = ['money', 'words', 'fake', 'pressure', 'other'] as const;

class ReportBody {
  @IsUUID()
  memberId!: string;

  @ApiProperty({ enum: reasons }) @IsIn(reasons)
  reason!: (typeof reasons)[number];

  @IsOptional() @IsString() @MaxLength(1000)
  details?: string;
}

@ApiTags('Signalements')
@ApiBearerAuth()
@Controller('reports')
export class ReportsController {
  constructor(private readonly db: Database) {}

  /**
   * Signale une personne rencontrée dans l'app. L'échange se ferme sans dire
   * pourquoi, et les deux membres ne se reverront plus.
   */
  @Post()
  @HttpCode(HttpStatus.NO_CONTENT)
  @Throttle({ default: { limit: 10, ttl: 3_600_000 } })
  report(@UserId() me: string, @Body() body: ReportBody): Promise<void> {
    return this.db.transaction(async (tx) => {
      const met = await tx.one(
        `select 1 where exists (select from app.daily_proposals where member_id = $1 and profile_id = $2)
            or exists (select from app.exchanges where (woman_id, man_id) in (($1, $2), ($2, $1)))`,
        [me, body.memberId],
      );
      if (!met) throw new ApiError(HttpStatus.NOT_FOUND, 'not_found');
      await tx.many(
        'insert into app.reports (reporter_id, reported_id, reason, details) values ($1, $2, $3, $4)',
        [me, body.memberId, body.reason, body.details ?? null],
      );
      await tx.many(
        `update app.exchanges set closed_at = now()
         where (woman_id, man_id) in (($1, $2), ($2, $1)) and closed_at is null`,
        [me, body.memberId],
      );
      await tx.many('delete from app.interests where (from_id, to_id) in (($1, $2), ($2, $1))', [me, body.memberId]);
    });
  }
}
