import { Body, Controller, Delete, Get, HttpCode, HttpStatus, Patch, Put } from '@nestjs/common';
import { ApiBearerAuth, ApiProperty, ApiTags } from '@nestjs/swagger';
import { Transform } from 'class-transformer';
import { IsBoolean, IsIn, IsInt, IsOptional, IsString, Length, Max, MaxLength, Min } from 'class-validator';
import { AllowSuspended, UserId } from '../auth/auth.guard.js';
import {
  type Gender, genders, maritalStatuses, type MemberRow, marriageDelays, minAge, practices, toSelf,
} from './member.js';
import { MembersService } from './members.service.js';

const Trim = () =>
  Transform(({ value }) => (typeof value === 'string' ? value.trim().replace(/\s+/g, ' ') : value));

export class SaveMemberBody {
  @Trim() @IsString() @Length(1, 24)
  firstName!: string;

  @IsInt() @Min(minAge) @Max(99)
  age!: number;

  @ApiProperty({ enum: genders }) @IsIn(genders)
  gender!: Gender;

  @ApiProperty({ enum: maritalStatuses }) @IsIn(maritalStatuses)
  maritalStatus!: MemberRow['marital_status'];

  @ApiProperty({ enum: marriageDelays }) @IsIn(marriageDelays)
  marriageDelay!: MemberRow['marriage_delay'];

  @ApiProperty({ enum: ['fr', 'en'] }) @IsIn(['fr', 'en'])
  language!: MemberRow['language'];

  @IsOptional() @Trim() @IsString() @MaxLength(80)
  occupation?: string;

  @IsOptional() @Trim() @IsString() @MaxLength(300)
  quote?: string;

  @ApiProperty({ enum: practices, required: false }) @IsOptional() @IsIn(practices)
  practice?: NonNullable<MemberRow['practice']>;

  @IsOptional() @IsInt() @Min(0) @Max(20)
  children?: number;

  @IsOptional() @IsBoolean()
  openToPolygamy?: boolean;

  @IsOptional() @IsBoolean()
  familyInformed?: boolean;

  @IsOptional() @IsBoolean()
  blurPhoto?: boolean;
}

export class SettingsBody {
  @IsOptional() @IsBoolean()
  blurPhoto?: boolean;

  @IsOptional() @IsBoolean()
  discreetAlerts?: boolean;

  @IsOptional() @IsBoolean()
  hidePresence?: boolean;

  @IsOptional() @IsBoolean()
  pause?: boolean;

  @ApiProperty({ enum: ['fr', 'en'], required: false }) @IsOptional() @IsIn(['fr', 'en'])
  language?: MemberRow['language'];
}

/** Âges recherchés ; `null` retire la limite. */
export class SeekingBody {
  @IsOptional() @IsInt() @Min(18) @Max(99)
  minAge?: number | null;

  @IsOptional() @IsInt() @Min(18) @Max(99)
  maxAge?: number | null;
}

@ApiTags('Mon compte')
@ApiBearerAuth()
@Controller('me')
export class MembersController {
  constructor(private readonly members: MembersService) {}

  @Get()
  @AllowSuspended()
  async me(@UserId() id: string) {
    return toSelf(await this.members.require(id));
  }

  @Put()
  async save(@UserId() id: string, @Body() body: SaveMemberBody) {
    return toSelf(await this.members.save(id, body));
  }

  @Patch('settings')
  async settings(@UserId() id: string, @Body() body: SettingsBody) {
    return toSelf(await this.members.updateSettings(id, body));
  }

  /** Les profils proposés dès demain respectent ces âges. */
  @Put('seeking')
  async seeking(@UserId() id: string, @Body() body: SeekingBody) {
    return toSelf(await this.members.updateSeeking(id, body.minAge ?? null, body.maxAge ?? null));
  }

  @Delete()
  @AllowSuspended()
  @HttpCode(HttpStatus.NO_CONTENT)
  delete(@UserId() id: string): Promise<void> {
    return this.members.delete(id);
  }
}
