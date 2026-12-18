import { Body, Controller, Delete, HttpCode, HttpStatus, Param, Put } from '@nestjs/common';
import { ApiBearerAuth, ApiProperty, ApiTags } from '@nestjs/swagger';
import { IsIn, IsString, Length } from 'class-validator';
import { UserId } from '../auth/auth.guard.js';
import { Database } from '../db/database.js';

class DeviceBody {
  @IsString() @Length(20, 4096)
  token!: string;

  @ApiProperty({ enum: ['android', 'ios'] }) @IsIn(['android', 'ios'])
  platform!: 'android' | 'ios';
}

@ApiTags('Notifications')
@ApiBearerAuth()
@Controller('me/devices')
export class DevicesController {
  constructor(private readonly db: Database) {}

  /** Un jeton appartient au dernier membre connecté sur ce téléphone. */
  @Put()
  @HttpCode(HttpStatus.NO_CONTENT)
  async register(@UserId() me: string, @Body() body: DeviceBody): Promise<void> {
    await this.db.many(
      `insert into app.devices (token, member_id, platform) select $1, $2, $3
       where exists (select from app.members where id = $2)
       on conflict (token) do update
         set member_id = excluded.member_id, platform = excluded.platform, updated_at = now()`,
      [body.token, me, body.platform],
    );
  }

  /** À la déconnexion : ce téléphone ne reçoit plus rien pour ce membre. */
  @Delete(':token')
  @HttpCode(HttpStatus.NO_CONTENT)
  async remove(@UserId() me: string, @Param('token') token: string): Promise<void> {
    await this.db.many('delete from app.devices where token = $1 and member_id = $2', [token, me]);
  }
}
