import { Body, Controller, HttpCode, HttpStatus, Inject, Post, Req } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { Throttle } from '@nestjs/throttler';
import { IsString, Matches } from 'class-validator';
import type { Request } from 'express';
import { CONFIG, type Config } from '../config.js';
import { mobileNumber } from './auth.controller.js';
import { AuthGateway } from './auth.gateway.js';
import { UserId } from './auth.guard.js';

class NewPhoneBody {
  @IsString()
  @Matches(/^\+[1-9]\d{6,14}$/)
  phone!: string;
}

class ConfirmPhoneBody extends NewPhoneBody {
  @IsString()
  @Matches(/^\d{6}$/)
  code!: string;
}

const tenMinutes = 10 * 60_000;

/**
 * Changer de numéro sans perdre son compte : nouvelle puce, numéro perdu.
 * Il faut être encore connecté sur son téléphone.
 */
@ApiTags('Mon compte')
@ApiBearerAuth()
@Controller('me/phone')
export class PhoneController {
  constructor(
    private readonly auth: AuthGateway,
    @Inject(CONFIG) private readonly config: Config,
  ) {}

  @Post()
  @HttpCode(HttpStatus.NO_CONTENT)
  @Throttle({ default: { limit: 3, ttl: tenMinutes } })
  request(@UserId() me: string, @Req() request: Request, @Body() { phone }: NewPhoneBody): Promise<void> {
    return this.auth.requestPhoneChange(token(request), me, mobileNumber(phone, this.config));
  }

  @Post('verify')
  @HttpCode(HttpStatus.OK)
  @Throttle({ default: { limit: 10, ttl: tenMinutes } })
  confirm(@UserId() me: string, @Req() request: Request, @Body() { phone, code }: ConfirmPhoneBody) {
    return this.auth.confirmPhoneChange(token(request), me, mobileNumber(phone, this.config), code);
  }
}

const token = (request: Request) => (request.headers.authorization ?? '').slice('Bearer '.length);
