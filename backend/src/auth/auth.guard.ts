import {
  type CanActivate,
  createParamDecorator,
  type ExecutionContext,
  HttpStatus,
  Injectable,
  SetMetadata,
} from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import type { Request } from 'express';
import { ApiError } from '../common/errors.js';
import { Database } from '../db/database.js';
import { AuthGateway } from './auth.gateway.js';

const PUBLIC = 'public';
const SUSPENDED_OK = 'suspendedOk';

/** Route ouverte sans connexion. Toutes les autres exigent un jeton. */
export const Public = () => SetMetadata(PUBLIC, true);

/**
 * Route permise à un compte suspendu : voir son compte et la raison,
 * écrire à l'équipe, ou supprimer son compte. Rien d'autre.
 */
export const AllowSuspended = () => SetMetadata(SUSPENDED_OK, true);

type Signed = Request & { userId: string };

@Injectable()
export class AuthGuard implements CanActivate {
  constructor(
    private readonly reflector: Reflector,
    private readonly auth: AuthGateway,
    private readonly db: Database,
  ) {}

  async canActivate(context: ExecutionContext): Promise<boolean> {
    if (this.reflector.getAllAndOverride(PUBLIC, [context.getHandler(), context.getClass()])) {
      return true;
    }
    const request = context.switchToHttp().getRequest<Signed>();
    const [scheme, token] = (request.headers.authorization ?? '').split(' ');
    const userId = scheme === 'Bearer' && token ? await this.auth.userIdOf(token) : undefined;
    if (!userId) throw new ApiError(HttpStatus.UNAUTHORIZED, 'unauthorized');
    request.userId = userId;
    const allowed = this.reflector.getAllAndOverride(SUSPENDED_OK, [context.getHandler(), context.getClass()]);
    if (!allowed) {
      const suspended = await this.db.one(
        'select 1 from app.members where id = $1 and suspended_at is not null',
        [userId],
      );
      if (suspended) throw new ApiError(HttpStatus.FORBIDDEN, 'suspended');
    }
    return true;
  }
}

/** Identifiant du membre connecté. */
export const UserId = createParamDecorator(
  (_: unknown, context: ExecutionContext) => context.switchToHttp().getRequest<Signed>().userId,
);
