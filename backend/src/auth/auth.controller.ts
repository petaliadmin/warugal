import { Body, Controller, HttpCode, HttpStatus, Inject, Post } from '@nestjs/common';
import { ApiTags } from '@nestjs/swagger';
import { Throttle } from '@nestjs/throttler';
import { IsString, Matches, MaxLength } from 'class-validator';
import { parsePhoneNumberFromString } from 'libphonenumber-js/mobile';
import { ApiError } from '../common/errors.js';
import { CONFIG, type Config } from '../config.js';
import { Database } from '../db/database.js';
import { AuthGateway } from './auth.gateway.js';
import { Public } from './auth.guard.js';

class PhoneBody {
  /** Numéro international, par exemple +221771234567. */
  @IsString()
  @Matches(/^\+[1-9]\d{6,14}$/)
  phone!: string;
}

class VerifyBody extends PhoneBody {
  @IsString()
  @Matches(/^\d{6}$/)
  code!: string;
}

class RefreshBody {
  @IsString()
  @MaxLength(4096)
  refreshToken!: string;
}

const tenMinutes = 10 * 60_000;

@Public()
@ApiTags('Connexion')
@Controller('auth')
export class AuthController {
  constructor(
    private readonly auth: AuthGateway,
    private readonly db: Database,
    @Inject(CONFIG) private readonly config: Config,
  ) {}

  /** Envoie un code à six chiffres par SMS. */
  @Post('code')
  @HttpCode(HttpStatus.NO_CONTENT)
  @Throttle({ default: { limit: 5, ttl: tenMinutes } })
  async sendCode(@Body() { phone }: PhoneBody): Promise<void> {
    await this.auth.sendCode(this.mobile(phone));
  }

  /** Échange le code contre des jetons. */
  @Post('verify')
  @HttpCode(HttpStatus.OK)
  @Throttle({ default: { limit: 10, ttl: tenMinutes } })
  async verify(@Body() { phone, code }: VerifyBody) {
    const { userId, tokens } = await this.auth.verifyCode(this.mobile(phone), code);
    const member = await this.db.one('select 1 from app.members where id = $1', [userId]);
    return { ...tokens, hasProfile: member !== undefined };
  }

  @Post('refresh')
  @HttpCode(HttpStatus.OK)
  @Throttle({ default: { limit: 30, ttl: tenMinutes } })
  refresh(@Body() { refreshToken }: RefreshBody) {
    return this.auth.refresh(refreshToken);
  }

  private mobile(input: string): string {
    return mobileNumber(input, this.config);
  }
}

/** N'accepte que les mobiles : un SMS vers un fixe est perdu. */
export function mobileNumber(input: string, config: Config): string {
  const phone = parsePhoneNumberFromString(input);
  if (!phone?.isValid()) {
    throw new ApiError(HttpStatus.UNPROCESSABLE_ENTITY, 'invalid_phone');
  }
  const allowed = config.smsCountries;
  if (allowed.size > 0 && !allowed.has(phone.country ?? '')) {
    throw new ApiError(HttpStatus.UNPROCESSABLE_ENTITY, 'country_not_supported');
  }
  return phone.number;
}
