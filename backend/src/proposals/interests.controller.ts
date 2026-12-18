import { Controller, Delete, Get, HttpCode, HttpStatus, Param, ParseUUIDPipe, Post } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { UserId } from '../auth/auth.guard.js';
import { ProposalsService } from './proposals.service.js';

@ApiTags('Intérêts')
@ApiBearerAuth()
@Controller('interests')
export class InterestsController {
  constructor(private readonly proposals: ProposalsService) {}

  /** Intérêts reçus et envoyés. */
  @Get()
  list(@UserId() me: string) {
    return this.proposals.list(me);
  }

  /** Répond oui à un intérêt reçu : l'échange s'ouvre. */
  @Post(':memberId/accept')
  @HttpCode(HttpStatus.OK)
  accept(@UserId() me: string, @Param('memberId', ParseUUIDPipe) memberId: string) {
    return this.proposals.interest(me, memberId, 'answer');
  }

  @Post(':memberId/decline')
  @HttpCode(HttpStatus.NO_CONTENT)
  decline(@UserId() me: string, @Param('memberId', ParseUUIDPipe) memberId: string): Promise<void> {
    return this.proposals.decline(me, memberId);
  }

  /** Retire un intérêt envoyé. */
  @Delete(':memberId')
  @HttpCode(HttpStatus.NO_CONTENT)
  withdraw(@UserId() me: string, @Param('memberId', ParseUUIDPipe) memberId: string): Promise<void> {
    return this.proposals.withdraw(me, memberId);
  }
}
