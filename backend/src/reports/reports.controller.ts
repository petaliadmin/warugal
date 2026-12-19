import {
  Body, Controller, HttpCode, HttpStatus, Post, UploadedFile, UseInterceptors,
} from '@nestjs/common';
import { FileInterceptor } from '@nestjs/platform-express';
import { ApiBearerAuth, ApiConsumes, ApiProperty, ApiTags } from '@nestjs/swagger';
import { Throttle } from '@nestjs/throttler';
import { Transform, Type } from 'class-transformer';
import { IsIn, IsInt, IsOptional, IsString, IsUUID, Length, Max, MaxLength, Min } from 'class-validator';
import type {} from 'multer';
import { AllowSuspended, UserId } from '../auth/auth.guard.js';
import { ApiError } from '../common/errors.js';
import { Database, type Queryable } from '../db/database.js';
import { isM4a, maxVoiceBytes, voiceMime } from '../media/media.service.js';

const reasons = ['money', 'words', 'fake', 'pressure', 'other'] as const;

class ReportBody {
  @IsUUID()
  memberId!: string;

  @ApiProperty({ enum: reasons }) @IsIn(reasons)
  reason!: (typeof reasons)[number];

  @IsOptional() @IsString() @MaxLength(1000)
  details?: string;
}

/** Signalement expliqué par la voix : les champs accompagnent le son. */
class VoiceReportBody {
  @IsUUID()
  memberId!: string;

  @Type(() => Number) @IsInt() @Min(1) @Max(120)
  seconds!: number;
}

class SupportBody {
  @Transform(({ value }) => (typeof value === 'string' ? value.trim() : value))
  @IsString() @Length(1, 2000)
  message!: string;
}

@ApiTags('Signalements')
@ApiBearerAuth()
@Controller()
export class ReportsController {
  constructor(private readonly db: Database) {}

  /**
   * Signale une personne rencontrée dans l'app. L'échange se ferme sans dire
   * pourquoi, et les deux membres ne se reverront plus.
   */
  @Post('reports')
  @HttpCode(HttpStatus.NO_CONTENT)
  @Throttle({ default: { limit: 10, ttl: 3_600_000 } })
  report(@UserId() me: string, @Body() body: ReportBody): Promise<void> {
    return this.db.transaction((tx) => record(tx, me, body.memberId, body.reason, body.details ?? null, null));
  }

  /** Le même signalement, raconté de vive voix plutôt que choisi dans une liste. */
  @Post('reports/voice')
  @HttpCode(HttpStatus.NO_CONTENT)
  @Throttle({ default: { limit: 10, ttl: 3_600_000 } })
  @ApiConsumes('multipart/form-data')
  @UseInterceptors(FileInterceptor('audio', { limits: { fileSize: maxVoiceBytes, files: 1, fields: 3 } }))
  reportByVoice(
    @UserId() me: string,
    @Body() body: VoiceReportBody,
    @UploadedFile() file?: Express.Multer.File,
  ): Promise<void> {
    const audio = file?.buffer;
    if (!audio?.length || !isM4a(audio)) throw new ApiError(HttpStatus.BAD_REQUEST, 'invalid_media');
    return this.db.transaction(async (tx) => {
      const media = await tx.one<{ id: string }>(
        `insert into app.media (owner_id, kind, mime, content, seconds)
         values ($1, 'voice', $2, $3, $4) returning id`,
        [me, voiceMime, audio, body.seconds],
      );
      await record(tx, me, body.memberId, 'other', null, media!.id);
    });
  }

  /** Message à l'équipe : une question, un problème, une idée. */
  @Post('support')
  @AllowSuspended()
  @HttpCode(HttpStatus.NO_CONTENT)
  @Throttle({ default: { limit: 5, ttl: 3_600_000 } })
  async support(@UserId() me: string, @Body() body: SupportBody): Promise<void> {
    await this.db.many(
      `insert into app.support_messages (member_id, body)
       select $1, $2 where exists (select from app.members where id = $1)`,
      [me, body.message],
    );
  }
}

async function record(
  tx: Queryable, me: string, memberId: string, reason: string, details: string | null, voiceId: string | null,
): Promise<void> {
  const met = await tx.one(
    `select 1 where exists (select from app.daily_proposals where member_id = $1 and profile_id = $2)
        or exists (select from app.exchanges where (woman_id, man_id) in (($1, $2), ($2, $1)))
        or exists (select from app.interests where (from_id, to_id) in (($1, $2), ($2, $1)))`,
    [me, memberId],
  );
  if (!met) throw new ApiError(HttpStatus.NOT_FOUND, 'not_found');
  await tx.many(
    'insert into app.reports (reporter_id, reported_id, reason, details, voice_id) values ($1, $2, $3, $4, $5)',
    [me, memberId, reason, details, voiceId],
  );
  await tx.many(
    `update app.exchanges set closed_at = now()
     where (woman_id, man_id) in (($1, $2), ($2, $1)) and closed_at is null`,
    [me, memberId],
  );
  await tx.many('delete from app.interests where (from_id, to_id) in (($1, $2), ($2, $1))', [me, memberId]);
}
