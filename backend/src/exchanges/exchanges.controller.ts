import {
  Body, Controller, Get, HttpCode, HttpStatus, Param, ParseIntPipe, ParseUUIDPipe, Post, Put, Query,
} from '@nestjs/common';
import { ApiBearerAuth, ApiProperty, ApiQuery, ApiTags } from '@nestjs/swagger';
import { Throttle } from '@nestjs/throttler';
import { Transform } from 'class-transformer';
import { IsBoolean, IsIn, IsInt, IsOptional, IsString, IsUUID, Length, MaxLength, Min } from 'class-validator';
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
