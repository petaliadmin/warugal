import { Controller, Delete, Get, HttpCode, HttpStatus, Param, ParseUUIDPipe, Post } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { UserId } from '../auth/auth.guard.js';
import { ProposalsService } from './proposals.service.js';

@ApiTags('Profils du jour')
@ApiBearerAuth()
@Controller('proposals')
export class ProposalsController {
  constructor(private readonly proposals: ProposalsService) {}

  @Get('today')
  today(@UserId() id: string) {
    return this.proposals.today(id);
  }

  @Post(':profileId/pass')
  @HttpCode(HttpStatus.NO_CONTENT)
  pass(@UserId() id: string, @Param('profileId', ParseUUIDPipe) profileId: string): Promise<void> {
    return this.proposals.pass(id, profileId);
  }

  @Post(':profileId/interest')
  @HttpCode(HttpStatus.OK)
  interest(@UserId() id: string, @Param('profileId', ParseUUIDPipe) profileId: string) {
    return this.proposals.interest(id, profileId);
  }

  @Delete(':profileId/decision')
  @HttpCode(HttpStatus.NO_CONTENT)
  undo(@UserId() id: string, @Param('profileId', ParseUUIDPipe) profileId: string): Promise<void> {
    return this.proposals.undo(id, profileId);
  }
}
