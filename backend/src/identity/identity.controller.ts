import {
  Controller, Get, HttpStatus, Put, UploadedFiles, UseInterceptors,
} from '@nestjs/common';
import { FileFieldsInterceptor } from '@nestjs/platform-express';
import { ApiBearerAuth, ApiConsumes, ApiTags } from '@nestjs/swagger';
import { Throttle } from '@nestjs/throttler';
import type {} from 'multer';
import { UserId } from '../auth/auth.guard.js';
import { ApiError } from '../common/errors.js';
import { IdentityService } from './identity.service.js';

/** Deux photos réduites par le téléphone ; l'ensemble reste sous la limite de 4,5 Mo de Vercel. */
const maxBytes = 2_000_000;

@ApiTags('Identité')
@ApiBearerAuth()
@Controller('me/identity')
export class IdentityController {
  constructor(private readonly identity: IdentityService) {}

  @Get()
  status(@UserId() me: string) {
    return this.identity.status(me);
  }

  /** Envoie la pièce d'identité et le selfie, pour une vérification par l'équipe. */
  @Put()
  @Throttle({ default: { limit: 5, ttl: 3_600_000 } })
  @ApiConsumes('multipart/form-data')
  @UseInterceptors(
    FileFieldsInterceptor([{ name: 'document', maxCount: 1 }, { name: 'selfie', maxCount: 1 }], {
      limits: { fileSize: maxBytes, files: 2, fields: 0 },
    }),
  )
  submit(
    @UserId() me: string,
    @UploadedFiles() files: { document?: Express.Multer.File[]; selfie?: Express.Multer.File[] } = {},
  ) {
    const document = files.document?.[0]?.buffer;
    const selfie = files.selfie?.[0]?.buffer;
    if (!document?.length || !selfie?.length) throw new ApiError(HttpStatus.BAD_REQUEST, 'invalid_media');
    return this.identity.submit(me, document, selfie);
  }
}
