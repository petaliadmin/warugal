import {
  Body, Controller, Get, HttpCode, HttpStatus, Param, ParseIntPipe, ParseUUIDPipe, Post, Put, Query,
  UploadedFile, UseInterceptors,
} from '@nestjs/common';
import { FileInterceptor } from '@nestjs/platform-express';
import { ApiBearerAuth, ApiConsumes, ApiProperty, ApiQuery, ApiTags } from '@nestjs/swagger';
import { Throttle } from '@nestjs/throttler';
import { Transform, Type } from 'class-transformer';
import type {} from 'multer';
import { ApiError } from '../common/errors.js';
import { maxVoiceBytes } from '../media/media.service.js';
import {
  IsBoolean, IsIn, IsInt, IsOptional, IsString, IsUUID, Length, Max, MaxLength, Min,
} from 'class-validator';
import { UserId } from '../auth/auth.guard.js';
import { ExchangesService } from './exchanges.service.js';
import type { Stage } from './rules.js';

const Trim = () => Transform(({ value }) => (typeof value === 'string' ? value.trim() : value));
const optionalInt = new ParseIntPipe({ optional: true });

class MessageBody {
  /** Choisi par le téléphone ; le même pour chaque nouvel essai. */
  @IsUUID()
  clientId!: string;

  @Trim() @IsString() @Length(1, 1000)
  text!: string;
}

/** Champs envoyés avec le son, en multipart. */
class VoiceBody {
  @IsUUID()
  clientId!: string;

  @Type(() => Number) @IsInt() @Min(1) @Max(120)
  seconds!: number;
}

class ReadBody {
  @IsInt() @Min(0)
  lastMessageId!: number;
}

class AgreeBody {
  @ApiProperty({ enum: ['families', 'engaged'] }) @IsIn(['families', 'engaged'])
  stage!: Stage;
}

class CloseBody {
  @IsOptional() @Trim() @IsString() @MaxLength(500)
  farewell?: string;
}

class PhotoBody {
  @IsBoolean()
  shown!: boolean;
}

@ApiTags('Échanges')
@ApiBearerAuth()
@Controller('exchanges')
export class ExchangesController {
  constructor(private readonly exchanges: ExchangesService) {}

  @Get()
  list(@UserId() me: string) {
    return this.exchanges.list(me);
  }

  @Get(':id/messages')
  @ApiQuery({ name: 'after', required: false, type: Number })
  @ApiQuery({ name: 'before', required: false, type: Number })
  messages(
    @UserId() me: string,
    @Param('id', ParseUUIDPipe) id: string,
    @Query('after', optionalInt) after?: number,
    @Query('before', optionalInt) before?: number,
  ) {
    return this.exchanges.messages(me, id, after, before);
  }

  @Post(':id/messages')
  @Throttle({ default: { limit: 40, ttl: 60_000 } })
  send(@UserId() me: string, @Param('id', ParseUUIDPipe) id: string, @Body() body: MessageBody) {
    return this.exchanges.send(me, id, body.clientId, body.text);
  }

  @Post(':id/voice')
  @Throttle({ default: { limit: 20, ttl: 60_000 } })
  @ApiConsumes('multipart/form-data')
  @UseInterceptors(
    FileInterceptor('audio', { limits: { fileSize: maxVoiceBytes, files: 1, fields: 4 } }),
  )
  sendVoice(
    @UserId() me: string,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() body: VoiceBody,
    @UploadedFile() file?: Express.Multer.File,
  ) {
    if (!file?.buffer.length) throw new ApiError(HttpStatus.BAD_REQUEST, 'invalid_media');
    return this.exchanges.sendVoice(me, id, body.clientId, file.buffer, body.seconds);
  }

  @Put(':id/read')
  @HttpCode(HttpStatus.NO_CONTENT)
  read(@UserId() me: string, @Param('id', ParseUUIDPipe) id: string, @Body() body: ReadBody) {
    return this.exchanges.read(me, id, body.lastMessageId);
  }

  @Post(':id/agreements')
  @HttpCode(HttpStatus.OK)
  agree(@UserId() me: string, @Param('id', ParseUUIDPipe) id: string, @Body() body: AgreeBody) {
    return this.exchanges.agree(me, id, body.stage);
  }

  @Post(':id/extension')
  @HttpCode(HttpStatus.OK)
  extend(@UserId() me: string, @Param('id', ParseUUIDPipe) id: string) {
    return this.exchanges.extend(me, id);
  }

  @Post(':id/close')
  @HttpCode(HttpStatus.NO_CONTENT)
  close(@UserId() me: string, @Param('id', ParseUUIDPipe) id: string, @Body() body: CloseBody) {
    return this.exchanges.close(me, id, body.farewell);
  }

  @Post(':id/photo-request')
  @HttpCode(HttpStatus.OK)
  requestPhoto(@UserId() me: string, @Param('id', ParseUUIDPipe) id: string) {
    return this.exchanges.requestPhoto(me, id);
  }

  @Put(':id/my-photo')
  showMyPhoto(@UserId() me: string, @Param('id', ParseUUIDPipe) id: string, @Body() body: PhotoBody) {
    return this.exchanges.showMyPhoto(me, id, body.shown);
  }
}
