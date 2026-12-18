import {
  Body, Controller, Delete, Get, HttpCode, HttpStatus, Param, ParseUUIDPipe, Put, Query, Res,
  UploadedFile, UseInterceptors,
} from '@nestjs/common';
import { Type } from 'class-transformer';
import { IsInt, Max, Min } from 'class-validator';
import { FileInterceptor } from '@nestjs/platform-express';
import { ApiBearerAuth, ApiBody, ApiConsumes, ApiQuery, ApiTags } from '@nestjs/swagger';
import { Throttle } from '@nestjs/throttler';
import type { Response } from 'express';
import type {} from 'multer';
import { UserId } from '../auth/auth.guard.js';
import { ApiError } from '../common/errors.js';
import { maxVoiceBytes, MediaService, type Variant } from './media.service.js';

/** Durée de la présentation vocale, envoyée avec le son. */
class VoiceIntroBody {
  @Type(() => Number) @IsInt() @Min(1) @Max(60)
  seconds!: number;
}

/** Le téléphone réduit la photo avant l'envoi ; 4 Mo laisse de la marge. */
export const maxPhotoBytes = 4_000_000;

@ApiTags('Photos et vocaux')
@ApiBearerAuth()
@Controller()
export class MediaController {
  constructor(private readonly media: MediaService) {}

  @Put('me/photo')
  @Throttle({ default: { limit: 10, ttl: 60_000 } })
  @ApiConsumes('multipart/form-data')
  @ApiBody({ schema: { type: 'object', properties: { photo: { type: 'string', format: 'binary' } } } })
  @UseInterceptors(FileInterceptor('photo', { limits: { fileSize: maxPhotoBytes, files: 1, fields: 0 } }))
  async setPhoto(@UserId() me: string, @UploadedFile() file?: Express.Multer.File) {
    if (!file?.buffer.length) throw new ApiError(HttpStatus.BAD_REQUEST, 'invalid_media');
    return { photoId: await this.media.setPhoto(me, file.buffer) };
  }

  @Delete('me/photo')
  @HttpCode(HttpStatus.NO_CONTENT)
  removePhoto(@UserId() me: string): Promise<void> {
    return this.media.removePhoto(me);
  }

  /** Présentation vocale, écoutée par les personnes à qui le profil est proposé. */
  @Put('me/voice')
  @Throttle({ default: { limit: 10, ttl: 60_000 } })
  @ApiConsumes('multipart/form-data')
  @UseInterceptors(FileInterceptor('audio', { limits: { fileSize: maxVoiceBytes, files: 1, fields: 2 } }))
  async setVoice(
    @UserId() me: string,
    @Body() body: VoiceIntroBody,
    @UploadedFile() file?: Express.Multer.File,
  ) {
    if (!file?.buffer.length) throw new ApiError(HttpStatus.BAD_REQUEST, 'invalid_media');
    return this.media.setVoice(me, file.buffer, body.seconds);
  }

  @Delete('me/voice')
  @HttpCode(HttpStatus.NO_CONTENT)
  removeVoice(@UserId() me: string): Promise<void> {
    return this.media.removeVoice(me);
  }

  /**
   * Un fichier ne change jamais : une nouvelle photo a un nouvel identifiant.
   * Le téléphone peut donc le garder indéfiniment, sans le retélécharger.
   */
  @Get('media/:id')
  @ApiQuery({ name: 'variant', required: false, enum: ['full', 'preview'] })
  async read(
    @UserId() me: string,
    @Param('id', ParseUUIDPipe) id: string,
    @Res() response: Response,
    @Query('variant') variant?: string,
  ): Promise<void> {
    const chosen: Variant = variant === 'preview' ? 'preview' : 'full';
    const file = await this.media.read(me, id, chosen);
    response
      .status(HttpStatus.OK)
      .set({
        'Content-Type': file.mime,
        'Content-Length': String(file.bytes.length),
        'Cache-Control': 'private, max-age=31536000, immutable',
      })
      .end(file.bytes);
  }
}
